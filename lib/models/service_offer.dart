import 'package:equatable/equatable.dart';

class ServiceOffer extends Equatable {
  const ServiceOffer({
    required this.id,
    required this.requestId,
    required this.providerId,
    required this.price,
    required this.note,
    required this.estimatedArrivalMinutes,
    required this.includesMaterials,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String requestId;
  final String providerId;
  final int price;
  final String note;
  final int estimatedArrivalMinutes;
  final bool includesMaterials;
  final int createdAt;
  final int updatedAt;

  factory ServiceOffer.fromMap(String id, Map<Object?, Object?> map) {
    return ServiceOffer(
      id: id,
      requestId: map['requestId']?.toString() ?? '',
      providerId: map['providerId']?.toString() ?? id,
      price: (map['price'] as num?)?.toInt() ?? 0,
      note: map['note']?.toString() ?? '',
      estimatedArrivalMinutes:
          (map['estimatedArrivalMinutes'] as num?)?.toInt() ?? 0,
      includesMaterials: map['includesMaterials'] as bool? ?? false,
      createdAt: (map['createdAt'] as num?)?.toInt() ?? 0,
      updatedAt: (map['updatedAt'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, Object?> toMap() => <String, Object?>{
    'requestId': requestId,
    'providerId': providerId,
    'price': price,
    'note': note,
    'estimatedArrivalMinutes': estimatedArrivalMinutes,
    'includesMaterials': includesMaterials,
    'createdAt': createdAt,
    'updatedAt': updatedAt,
  };

  @override
  List<Object?> get props => <Object?>[
    id,
    requestId,
    providerId,
    price,
    note,
    estimatedArrivalMinutes,
    includesMaterials,
    createdAt,
    updatedAt,
  ];
}
