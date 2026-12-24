/// Strongly typed data models for the Claypresso Seller Android app.
/// Mirrors the normalized backend API responses.
library;

class OwnerUser {
  final String id;
  final String name;
  final String email;
  final String? phone;
  final String role;

  const OwnerUser({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    required this.role,
  });

  String get firstName => name.trim().isEmpty ? 'Owner' : name.trim().split(' ').first;

  factory OwnerUser.fromJson(Map<String, dynamic> json) {
    final fullName = json['name']?.toString().trim() ??
        '${json['firstName'] ?? ''} ${json['lastName'] ?? ''}'.trim();
    return OwnerUser(
      id: json['id']?.toString() ?? '',
      name: fullName.isEmpty ? 'Studio Owner' : fullName,
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString(),
      role: json['role']?.toString() ?? 'ADMIN',
    );
  }
}

class DiscountItem {
  final String id;
  final String code;
  final String type; // PERCENTAGE | FIXED
  final double value;
  final double minimumOrderValue;
  final int usedCount;
  final bool active;

  const DiscountItem({
    required this.id,
    required this.code,
    required this.type,
    required this.value,
    required this.minimumOrderValue,
    required this.usedCount,
    required this.active,
  });

  String get displayLabel => type == 'PERCENTAGE'
      ? '${value.toStringAsFixed(value.truncateToDouble() == value ? 0 : 1)}% OFF'
      : '₹${value.toStringAsFixed(value.truncateToDouble() == value ? 0 : 1)} OFF';

  factory DiscountItem.fromJson(Map<String, dynamic> json) => DiscountItem(
        id: json['id']?.toString() ?? '',
        code: json['code']?.toString() ?? '',
        type: json['type']?.toString() ?? 'PERCENTAGE',
        value: (json['value'] as num?)?.toDouble() ?? 0,
        minimumOrderValue: (json['minimumOrderValue'] as num?)?.toDouble() ?? 0,
        usedCount: (json['usedCount'] as num?)?.toInt() ?? 0,
        active: json['active'] == true,
      );
}

class ReviewItem {
  final String id;
  final String productName;
  final String authorName;
  final int rating;
  final String content;
  final String status;

  const ReviewItem({
    required this.id,
    required this.productName,
    required this.authorName,
    required this.rating,
    required this.content,
    required this.status,
  });

  factory ReviewItem.fromJson(Map<String, dynamic> json) => ReviewItem(
        id: json['id']?.toString() ?? '',
        productName: json['productName']?.toString() ?? '',
        authorName: json['authorName']?.toString() ?? 'Customer',
        rating: (json['rating'] as num?)?.toInt() ?? 5,
        content: json['content']?.toString() ?? '',
        status: json['status']?.toString() ?? 'PENDING',
      );
}

class CustomerItem {
  final String id;
  final String name;
  final String email;
  final String phone;
  final int orderCount;
  final double totalSpend;

  const CustomerItem({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.orderCount,
    required this.totalSpend,
  });

  factory CustomerItem.fromJson(Map<String, dynamic> json) => CustomerItem(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? 'Customer',
        email: json['email']?.toString() ?? '',
        phone: json['phone']?.toString() ?? '—',
        orderCount: (json['orderCount'] as num?)?.toInt() ?? 0,
        totalSpend: (json['totalSpend'] as num?)?.toDouble() ?? 0,
      );
}
