import 'package:equatable/equatable.dart';
import 'routine_model.dart';

/// FR-4.2: ပစ္စည်း PAO သက်တမ်း အခြေအနေ။
enum ExpiryStatus {
  active('Active', 'အသုံးပြုနိုင်သည်'),
  expiringSoon('Expiring Soon', 'သက်တမ်းကုန်ခါနီး'),
  expired('Expired', 'သက်တမ်းကုန်ဆုံးပြီး');

  final String apiValue;
  final String labelMy;
  const ExpiryStatus(this.apiValue, this.labelMy);
}

/// FR-4.1 & FR-4.2: အလှကုန်ပစ္စည်း Shelf နှင့် PAO Tracker Model ဖြစ်သည်။
class ProductModel extends Equatable {
  final String clientId;
  final String userId;
  final String brand;
  final String name;
  final ProductCategory category;
  final List<String> activeIngredients;
  final DateTime? openedDate;
  final int paoMonths;
  final String? notes;
  final int schemaVersion;
  final bool isDeleted;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ProductModel({
    required this.clientId,
    this.userId = 'default_user',
    required this.brand,
    required this.name,
    this.category = ProductCategory.serum,
    this.activeIngredients = const [],
    this.openedDate,
    this.paoMonths = 12,
    this.notes,
    this.schemaVersion = 1,
    this.isDeleted = false,
    required this.createdAt,
    required this.updatedAt,
  });

  /// FR-4.2: opened_date + PAO_months မှ သက်တမ်းကုန်ဆုံးရက် တွက်ချက်သည်။
  DateTime? get expiryDate {
    if (openedDate == null) return null;
    final o = openedDate!.toUtc();
    final totalMonths = (o.month - 1) + paoMonths;
    final targetYear = o.year + (totalMonths ~/ 12);
    final targetMonth = (totalMonths % 12) + 1;
    final lastDayOfTargetMonth = DateTime.utc(targetYear, targetMonth + 1, 0).day;
    final targetDay = o.day > lastDayOfTargetMonth ? lastDayOfTargetMonth : o.day;
    return DateTime.utc(targetYear, targetMonth, targetDay, o.hour, o.minute, o.second);
  }

  /// ကျန်ရှိသော ရက်အရေအတွက် တွက်ချက်ခြင်း။
  int? daysRemaining({DateTime? referenceTime}) {
    final exp = expiryDate;
    if (exp == null) return null;
    final now = (referenceTime ?? DateTime.now()).toUtc();
    final expDateOnly = DateTime.utc(exp.year, exp.month, exp.day);
    final nowDateOnly = DateTime.utc(now.year, now.month, now.day);
    return expDateOnly.difference(nowDateOnly).inDays;
  }

  /// FR-4.2: Active / Expiring Soon (<= 14 days) / Expired သတ်မှတ်ခြင်း။
  ExpiryStatus expiryStatus({DateTime? referenceTime}) {
    final remaining = daysRemaining(referenceTime: referenceTime);
    if (remaining == null) return ExpiryStatus.active;
    if (remaining <= 0) return ExpiryStatus.expired;
    if (remaining <= 14) return ExpiryStatus.expiringSoon;
    return ExpiryStatus.active;
  }

  ProductModel copyWith({
    String? clientId,
    String? userId,
    String? brand,
    String? name,
    ProductCategory? category,
    List<String>? activeIngredients,
    DateTime? openedDate,
    bool clearOpenedDate = false,
    int? paoMonths,
    String? notes,
    int? schemaVersion,
    bool? isDeleted,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ProductModel(
      clientId: clientId ?? this.clientId,
      userId: userId ?? this.userId,
      brand: brand ?? this.brand,
      name: name ?? this.name,
      category: category ?? this.category,
      activeIngredients: activeIngredients ?? this.activeIngredients,
      openedDate: clearOpenedDate ? null : (openedDate ?? this.openedDate),
      paoMonths: paoMonths ?? this.paoMonths,
      notes: notes ?? this.notes,
      schemaVersion: schemaVersion ?? this.schemaVersion,
      isDeleted: isDeleted ?? this.isDeleted,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'client_id': clientId,
      'user_id': userId,
      'brand': brand,
      'name': name,
      'category': category.apiValue,
      'active_ingredients': activeIngredients,
      'opened_date': openedDate?.toUtc().toIso8601String(),
      'pao_months': paoMonths,
      'notes': notes,
      'schema_version': schemaVersion,
      'is_deleted': isDeleted,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now().toUtc();
    return ProductModel(
      clientId: json['client_id'] as String? ?? '',
      userId: json['user_id'] as String? ?? 'default_user',
      brand: json['brand'] as String? ?? '',
      name: json['name'] as String? ?? '',
      category: ProductCategory.fromApi(json['category'] as String?),
      activeIngredients: (json['active_ingredients'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      openedDate: json['opened_date'] != null
          ? DateTime.tryParse(json['opened_date'] as String)?.toUtc()
          : null,
      paoMonths: json['pao_months'] as int? ?? 12,
      notes: json['notes'] as String?,
      schemaVersion: json['schema_version'] as int? ?? 1,
      isDeleted: json['is_deleted'] as bool? ?? false,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '')?.toUtc() ?? now,
      updatedAt: DateTime.tryParse(json['updated_at'] as String? ?? '')?.toUtc() ?? now,
    );
  }

  @override
  List<Object?> get props => [
        clientId,
        userId,
        brand,
        name,
        category,
        activeIngredients,
        openedDate,
        paoMonths,
        notes,
        schemaVersion,
        isDeleted,
        createdAt,
        updatedAt,
      ];
}
