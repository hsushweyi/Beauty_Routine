import 'package:equatable/equatable.dart';

/// FR-1.2: အလှကုန်ပစ္စည်း အမျိုးအစားများ။
enum ProductCategory {
  cleanser('Cleanser', 'မျက်နှာသစ်ဆေး'),
  toner('Toner', 'တိုနာ'),
  serum('Serum', 'ဆီရမ်'),
  moisturizer('Moisturizer', 'အစိုဓာတ်ခရင်မ်'),
  sunscreen('Sunscreen', 'နေရောင်ကာ'),
  mask('Mask', 'မျက်နှာဖုံး'),
  other('Other', 'အခြား');

  final String apiValue;
  final String labelMy;
  const ProductCategory(this.apiValue, this.labelMy);

  static ProductCategory fromApi(String? value) {
    return ProductCategory.values.firstWhere(
      (e) => e.apiValue.toLowerCase() == (value ?? '').toLowerCase(),
      orElse: () => ProductCategory.other,
    );
  }
}

/// FR-1.1: Routine အမျိုးအစားများ။
enum RoutineType {
  morning('morning', 'မနက်ပိုင်း'),
  night('night', 'ညပိုင်း'),
  exfoliation('exfoliation', 'Exfoliation နေ့'),
  custom('custom', 'ကိုယ်ပိုင်');

  final String apiValue;
  final String labelMy;
  const RoutineType(this.apiValue, this.labelMy);

  static RoutineType fromApi(String? value) {
    return RoutineType.values.firstWhere(
      (e) => e.apiValue.toLowerCase() == (value ?? '').toLowerCase(),
      orElse: () => RoutineType.custom,
    );
  }
}

/// FR-1.2: Routine တစ်ခုအတွင်းရှိ အဆင့်တစ်ခုချင်းစီ Model (၁၀ စက္ကန့်မှ မိနစ် ၃၀ အထိ)။
class RoutineStepModel extends Equatable {
  final String id;
  final int orderIndex;
  final String productName;
  final ProductCategory category;
  final String instructions;
  final int durationSeconds;
  final List<String> activeIngredients;
  final String? productId;

  const RoutineStepModel({
    required this.id,
    required this.orderIndex,
    required this.productName,
    required this.category,
    this.instructions = '',
    this.durationSeconds = 60,
    this.activeIngredients = const [],
    this.productId,
  });

  /// အချိန်ကြာမြင့်ချိန်ကို 10s..1800s အတွင်း ကန့်သတ်ပေးသည်။
  int get clampedDurationSeconds => durationSeconds.clamp(10, 1800);

  RoutineStepModel copyWith({
    String? id,
    int? orderIndex,
    String? productName,
    ProductCategory? category,
    String? instructions,
    int? durationSeconds,
    List<String>? activeIngredients,
    String? productId,
  }) {
    return RoutineStepModel(
      id: id ?? this.id,
      orderIndex: orderIndex ?? this.orderIndex,
      productName: productName ?? this.productName,
      category: category ?? this.category,
      instructions: instructions ?? this.instructions,
      durationSeconds: (durationSeconds ?? this.durationSeconds).clamp(10, 1800),
      activeIngredients: activeIngredients ?? this.activeIngredients,
      productId: productId ?? this.productId,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'order_index': orderIndex,
      'product_name': productName,
      'category': category.apiValue,
      'instructions': instructions,
      'duration_seconds': clampedDurationSeconds,
      'active_ingredients': activeIngredients,
      'product_id': productId,
    };
  }

  factory RoutineStepModel.fromJson(Map<String, dynamic> json) {
    return RoutineStepModel(
      id: json['id'] as String? ?? '',
      orderIndex: json['order_index'] as int? ?? 0,
      productName: json['product_name'] as String? ?? '',
      category: ProductCategory.fromApi(json['category'] as String?),
      instructions: json['instructions'] as String? ?? '',
      durationSeconds: ((json['duration_seconds'] as int?) ?? 60).clamp(10, 1800),
      activeIngredients: (json['active_ingredients'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      productId: json['product_id'] as String?,
    );
  }

  @override
  List<Object?> get props => [
        id,
        orderIndex,
        productName,
        category,
        instructions,
        durationSeconds,
        activeIngredients,
        productId,
      ];
}

/// FR-1.1: Skincare Routine Data Model (JSON Serializable + Schema Version)။
class RoutineModel extends Equatable {
  final String clientId;
  final String userId;
  final String name;
  final RoutineType routineType;
  final List<RoutineStepModel> steps;
  final bool autoAdvance;
  final String? reminderTime;
  final bool isTemplate;
  final int schemaVersion;
  final bool isDeleted;
  final DateTime createdAt;
  final DateTime updatedAt;

  const RoutineModel({
    required this.clientId,
    this.userId = 'default_user',
    required this.name,
    this.routineType = RoutineType.morning,
    this.steps = const [],
    this.autoAdvance = true,
    this.reminderTime,
    this.isTemplate = false,
    this.schemaVersion = 1,
    this.isDeleted = false,
    required this.createdAt,
    required this.updatedAt,
  });

  int get totalDurationSeconds =>
      steps.fold<int>(0, (sum, step) => sum + step.clampedDurationSeconds);

  RoutineModel copyWith({
    String? clientId,
    String? userId,
    String? name,
    RoutineType? routineType,
    List<RoutineStepModel>? steps,
    bool? autoAdvance,
    String? reminderTime,
    bool clearReminderTime = false,
    bool? isTemplate,
    int? schemaVersion,
    bool? isDeleted,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return RoutineModel(
      clientId: clientId ?? this.clientId,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      routineType: routineType ?? this.routineType,
      steps: steps ?? this.steps,
      autoAdvance: autoAdvance ?? this.autoAdvance,
      reminderTime: clearReminderTime ? null : (reminderTime ?? this.reminderTime),
      isTemplate: isTemplate ?? this.isTemplate,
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
      'name': name,
      'routine_type': routineType.apiValue,
      'steps': steps.map((s) => s.toJson()).toList(),
      'auto_advance': autoAdvance,
      'reminder_time': reminderTime,
      'is_template': isTemplate,
      'schema_version': schemaVersion,
      'is_deleted': isDeleted,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }

  factory RoutineModel.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now().toUtc();
    return RoutineModel(
      clientId: json['client_id'] as String? ?? '',
      userId: json['user_id'] as String? ?? 'default_user',
      name: json['name'] as String? ?? '',
      routineType: RoutineType.fromApi(json['routine_type'] as String?),
      steps: (json['steps'] as List<dynamic>? ?? [])
          .map((e) => RoutineStepModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      autoAdvance: json['auto_advance'] as bool? ?? true,
      reminderTime: json['reminder_time'] as String?,
      isTemplate: json['is_template'] as bool? ?? false,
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
        name,
        routineType,
        steps,
        autoAdvance,
        reminderTime,
        isTemplate,
        schemaVersion,
        isDeleted,
        createdAt,
        updatedAt,
      ];
}
