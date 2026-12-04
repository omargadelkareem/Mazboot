import '../models/chat_message.dart';
import '../models/provider_conversation.dart';
import '../models/service_offer.dart';
import '../models/service_order.dart';
import '../models/technician.dart';

abstract class ProviderRepository {
  bool get isDemo;

  String get currentUid;

  Stream<Technician?> watchProfile();

  Stream<List<ServiceOrder>> watchOrders();

  Stream<ServiceOrder?> watchOrder(String orderId);

  Stream<ServiceOffer?> watchOffer(String orderId);

  Stream<List<ProviderConversation>> watchConversations();

  Stream<List<ChatMessage>> watchMessages(String orderId);

  Future<void> setAvailability(bool available);

  Future<void> updateProfile({
    required String name,
    required String bio,
    required int experienceYears,
    required List<String> services,
  });

  Future<void> updateOrderStatus(String orderId, ServiceOrderStatus status);

  Future<void> submitOffer({
    required String orderId,
    required int price,
    required String note,
    required int estimatedArrivalMinutes,
    required bool includesMaterials,
  });

  Future<void> sendMessage({
    required String orderId,
    required String customerId,
    required String text,
    String? imageBase64,
  });

  Future<void> dispose();
}
