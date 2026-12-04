import 'package:cloud_firestore/cloud_firestore.dart';

/// One medicine in the inventory.
class Medicine {
  const Medicine({
    required this.id,
    required this.name,
    required this.brand,
    required this.type,
    required this.mg,
    required this.quantity,
    required this.expiryDate,
    this.createdAt,
  });

  /// Choices for the Type drop-down.
  static const types = ['Tablet', 'Capsule', 'Syrup', 'Injection', 'Drops'];

  /// A medicine is "expiring soon" when it has this many days or less left.
  static const expiringSoonDays = 30;

  final String id;
  final String name;
  final String brand;
  final String type;
  final int mg;
  final int quantity;
  final DateTime expiryDate;

  /// When the medicine was added. It is null for a moment right after adding,
  /// until the server confirms the time.
  final DateTime? createdAt;

  factory Medicine.fromMap(String id, Map<String, dynamic> data) {
    return Medicine(
      id: id,
      name: (data['name'] as String?) ?? '',
      brand: (data['brand'] as String?) ?? '',
      type: (data['type'] as String?) ?? types.first,
      mg: ((data['mg'] as num?) ?? 0).toInt(),
      quantity: ((data['quantity'] as num?) ?? 0).toInt(),
      expiryDate: (data['expiryDate'] as Timestamp).toDate(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'brand': brand,
      'type': type,
      'mg': mg,
      'quantity': quantity,
      'expiryDate': Timestamp.fromDate(
        DateTime(expiryDate.year, expiryDate.month, expiryDate.day),
      ),
    };
  }

  Medicine copyWith({
    String? name,
    String? brand,
    String? type,
    int? mg,
    int? quantity,
    DateTime? expiryDate,
  }) {
    return Medicine(
      id: id,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      type: type ?? this.type,
      mg: mg ?? this.mg,
      quantity: quantity ?? this.quantity,
      expiryDate: expiryDate ?? this.expiryDate,
      createdAt: createdAt,
    );
  }

  /// Days from today until the expiry date. Negative means already expired.
  int get daysLeft {
    final now = DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    final end = DateTime.utc(expiryDate.year, expiryDate.month, expiryDate.day);
    return end.difference(today).inDays;
  }

  bool get isExpired => daysLeft < 0;
  bool get isExpiringSoon => daysLeft <= expiringSoonDays;
  bool get isOutOfStock => quantity <= 0;

  String get expiryLabel => formatDate(expiryDate);

  /// 2027-05-24
  static String formatDate(DateTime d) {
    final month = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$month-$day';
  }
}