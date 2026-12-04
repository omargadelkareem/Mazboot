import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

import '../core/config/app_config.dart';
import '../core/services/auth_service.dart';
import '../models/chat_message.dart';
import '../models/provider_conversation.dart';
import '../models/service_offer.dart';
import '../models/service_order.dart';
import '../models/technician.dart';
import 'provider_repository.dart';

class FirebaseProviderRepository implements ProviderRepository {
  FirebaseProviderRepository({
    required this.authService,
    FirebaseDatabase? database,
  }) : _database =
           database ??
           (AppConfig.firebaseDatabaseUrl.isEmpty
               ? FirebaseDatabase.instance
               : FirebaseDatabase.instanceFor(
                   app: Firebase.app(),
                   databaseURL: AppConfig.firebaseDatabaseUrl,
                 ));

  final AuthService authService;
  final FirebaseDatabase _database;

  DatabaseReference get _root => _database.ref();

  @override
  bool get isDemo => false;

  @override
  String get currentUid {
    final uid = authService.currentProviderUid;
    if (uid == null) throw StateError('سجّل دخول بحساب الصنايعي أولًا');
    return uid;
  }

  @override
  Stream<Technician?> watchProfile() {
    return _root.child('public_providers/$currentUid').onValue.map((event) {
      final map = _map(event.snapshot.value);
      return map == null ? null : Technician.fromMap(currentUid, map);
    });
  }

  @override
  Stream<List<ServiceOrder>> watchOrders() {
    late final StreamController<List<ServiceOrder>> controller;
    StreamSubscription<DatabaseEvent>? openSubscription;
    StreamSubscription<DatabaseEvent>? assignedSubscription;
    var openRequests = <ServiceOrder>[];
    var assignedOrders = <ServiceOrder>[];

    void emitOrders() {
      if (controller.isClosed) return;
      final byId = <String, ServiceOrder>{
        for (final order in openRequests) order.id: order,
        for (final order in assignedOrders) order.id: order,
      };
      final values = byId.values.toList()
        ..sort(
          (first, second) => second.createdAt.compareTo(first.createdAt),
        );
      controller.add(values);
    }

    Future<void> start() async {
      try {
        final profileSnapshot = await _root
            .child('public_providers/$currentUid')
            .get();
        final profileMap = _map(profileSnapshot.value);
        final categoryId = profileMap?['categoryId']?.toString() ?? '';
        final canReceiveRequests =
            profileMap?['approvalStatus']?.toString() == 'approved' &&
            profileMap?['subscriptionActive'] == true &&
            profileMap?['isActive'] == true &&
            profileMap?['isAvailable'] == true;
        if (categoryId.isNotEmpty && canReceiveRequests) {
          openSubscription = _root
              .child('open_requests/$categoryId')
              .onValue
              .listen(
                (event) {
                  openRequests = _children(event.snapshot.value)
                      .map(
                        (entry) => ServiceOrder.fromMap(entry.key, entry.value),
                      )
                      .where(
                        (order) =>
                            order.status == ServiceOrderStatus.awaitingOffers,
                      )
                      .toList();
                  emitOrders();
                },
                onError: controller.addError,
              );
        }
        assignedSubscription = _root
            .child('orders')
            .orderByChild('technicianId')
            .equalTo(currentUid)
            .onValue
            .listen(
              (event) {
                assignedOrders = _children(event.snapshot.value)
                    .map(
                      (entry) => ServiceOrder.fromMap(entry.key, entry.value),
                    )
                    .toList();
                emitOrders();
              },
              onError: controller.addError,
            );
        emitOrders();
      } catch (error, stackTrace) {
        controller.addError(error, stackTrace);
      }
    }

    controller = StreamController<List<ServiceOrder>>(
      onListen: () => unawaited(start()),
      onCancel: () async {
        await openSubscription?.cancel();
        await assignedSubscription?.cancel();
      },
    );
    return controller.stream;
  }

  @override
  Stream<ServiceOrder?> watchOrder(String orderId) {
    return (() async* {
      final profile = await _root.child('public_providers/$currentUid').get();
      final profileMap = _map(profile.value);
      final categoryId = profileMap?['categoryId']?.toString() ?? '';
      final canReceiveRequests =
          profileMap?['approvalStatus']?.toString() == 'approved' &&
          profileMap?['subscriptionActive'] == true &&
          profileMap?['isActive'] == true &&
          profileMap?['isAvailable'] == true;
      if (categoryId.isNotEmpty && canReceiveRequests) {
        final openReference = _root.child(
          'open_requests/$categoryId/$orderId',
        );
        final openSnapshot = await openReference.get();
        if (openSnapshot.exists) {
          yield* openReference.onValue.map((event) {
            final map = _map(event.snapshot.value);
            return map == null ? null : ServiceOrder.fromMap(orderId, map);
          });
          return;
        }
      }
      final assignedReference = _root.child('orders/$orderId');
      final assigned = await assignedReference.get();
      final assignedMap = _map(assigned.value);
      if (assignedMap == null ||
          assignedMap['technicianId']?.toString() != currentUid) {
        yield null;
        return;
      }
      yield* assignedReference.onValue.map((event) {
        final map = _map(event.snapshot.value);
        return map == null ? null : ServiceOrder.fromMap(orderId, map);
      });
    })();
  }

  @override
  Stream<ServiceOffer?> watchOffer(String orderId) {
    return _root.child('offers/$orderId/$currentUid').onValue.map((event) {
      final map = _map(event.snapshot.value);
      return map == null ? null : ServiceOffer.fromMap(currentUid, map);
    });
  }

  @override
  Stream<List<ProviderConversation>> watchConversations() {
    return _root
        .child('chats')
        .orderByChild('technicianId')
        .equalTo(currentUid)
        .onValue
        .map((event) {
          final values = _children(event.snapshot.value)
              .map(
                (entry) => ProviderConversation.fromMap(entry.key, entry.value),
              )
              .toList();
          values.sort(
            (first, second) =>
                second.lastMessageAt.compareTo(first.lastMessageAt),
          );
          return values;
        });
  }

  @override
  Stream<List<ChatMessage>> watchMessages(String orderId) {
    final chat = _root.child('chats/$orderId');
    unawaited(chat.child('technicianUnreadCount').set(0));
    return chat.child('messages').limitToLast(150).onValue.map((event) {
      final values = _children(
        event.snapshot.value,
      ).map((entry) => ChatMessage.fromMap(entry.key, entry.value)).toList();
      values.sort((first, second) => first.sentAt.compareTo(second.sentAt));
      return values;
    });
  }

  @override
  Future<void> setAvailability(bool available) {
    return _root
        .child('public_providers/$currentUid/isAvailable')
        .set(available);
  }

  @override
  Future<void> updateProfile({
    required String name,
    required String bio,
    required int experienceYears,
    required List<String> services,
  }) {
    return _root.child('public_providers/$currentUid').update(<String, Object?>{
      'name': name.trim(),
      'bio': bio.trim(),
      'experienceYears': experienceYears,
      'services': services,
    });
  }

  @override
  Future<void> updateOrderStatus(
    String orderId,
    ServiceOrderStatus status,
  ) async {
    final reference = _root.child('orders/$orderId');
    final snapshot = await reference.get();
    final map = _map(snapshot.value);
    if (map == null || map['technicianId']?.toString() != currentUid) {
      throw StateError('الطلب غير موجود أو لا يخص هذا الحساب');
    }
    final current = ServiceOrder.statusFromName(map['status']?.toString());
    if (!_canMove(current, status)) {
      throw StateError(
        'لا يمكن تغيير الطلب من ${current.label} إلى ${status.label}',
      );
    }
    await reference.update(<String, Object?>{
      'status': status.name,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    });
  }

  @override
  Future<void> submitOffer({
    required String orderId,
    required int price,
    required String note,
    required int estimatedArrivalMinutes,
    required bool includesMaterials,
  }) async {
    if (price < 1 || price > 1000000) {
      throw StateError('اكتب سعر عرض صحيح');
    }
    if (note.trim().length < 3 || note.trim().length > 500) {
      throw StateError('اكتب تفاصيل مختصرة للعرض');
    }
    if (estimatedArrivalMinutes < 10 || estimatedArrivalMinutes > 1440) {
      throw StateError('وقت الوصول لازم يكون بين 10 دقائق و24 ساعة');
    }
    final existing = await _root.child('offers/$orderId/$currentUid').get();
    final existingMap = _map(existing.value);
    final now = DateTime.now().millisecondsSinceEpoch;
    final offer = ServiceOffer(
      id: currentUid,
      requestId: orderId,
      providerId: currentUid,
      price: price,
      note: note.trim(),
      estimatedArrivalMinutes: estimatedArrivalMinutes,
      includesMaterials: includesMaterials,
      createdAt: (existingMap?['createdAt'] as num?)?.toInt() ?? now,
      updatedAt: now,
    );
    await _root.child('offers/$orderId/$currentUid').set(offer.toMap());
  }

  @override
  Future<void> sendMessage({
    required String orderId,
    required String customerId,
    required String text,
    String? imageBase64,
  }) async {
    final chat = _root.child('chats/$orderId');
    final messageReference = chat.child('messages').push();
    final messageId = messageReference.key;
    if (messageId == null) throw StateError('تعذر إرسال الرسالة');
    final now = DateTime.now().millisecondsSinceEpoch;
    final message = ChatMessage(
      id: messageId,
      senderId: currentUid,
      text: text.trim(),
      sentAt: now,
      imageBase64: imageBase64,
    );
    await _root.update(<String, Object?>{
      'chats/$orderId/messages/$messageId': message.toMap(),
      'chats/$orderId/lastMessage': text.trim().isEmpty ? 'صورة' : text.trim(),
      'chats/$orderId/lastMessageAt': now,
      'chats/$orderId/technicianUnreadCount': 0,
      'chats/$orderId/customerUnreadCount': ServerValue.increment(1),
    });
  }

  @override
  Future<void> dispose() async {}

  static bool _canMove(ServiceOrderStatus current, ServiceOrderStatus next) {
    if (current == next) return true;
    return switch (current) {
      ServiceOrderStatus.awaitingOffers => false,
      ServiceOrderStatus.sent =>
        next == ServiceOrderStatus.accepted ||
            next == ServiceOrderStatus.cancelled,
      ServiceOrderStatus.accepted =>
        next == ServiceOrderStatus.onTheWay ||
            next == ServiceOrderStatus.cancelled,
      ServiceOrderStatus.onTheWay =>
        next == ServiceOrderStatus.inProgress ||
            next == ServiceOrderStatus.cancelled,
      ServiceOrderStatus.inProgress => next == ServiceOrderStatus.completed,
      ServiceOrderStatus.completed || ServiceOrderStatus.cancelled => false,
    };
  }

  static Map<Object?, Object?>? _map(Object? value) {
    if (value is Map<Object?, Object?>) return value;
    if (value is Map) return Map<Object?, Object?>.from(value);
    return null;
  }

  static List<_MapEntry> _children(Object? value) {
    final map = _map(value);
    if (map == null) return const <_MapEntry>[];
    return map.entries
        .map((entry) {
          final child = _map(entry.value);
          return child == null ? null : _MapEntry(entry.key.toString(), child);
        })
        .whereType<_MapEntry>()
        .toList();
  }
}

class _MapEntry {
  const _MapEntry(this.key, this.value);

  final String key;
  final Map<Object?, Object?> value;
}
