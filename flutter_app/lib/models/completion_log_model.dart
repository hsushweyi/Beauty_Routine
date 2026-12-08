import 'package:equatable/equatable.dart';

/// FR-3.1, FR-3.2, FR-3.3: Routine ပြီးမြောက်မှု မှတ်တမ်း၊
/// Skin Condition Emoji/Notes နှင့် Sandboxed Photo Path Model ဖြစ်သည်။
class CompletionLogModel extends Equatable {
  final String clientId;
  final String userId;
  final String routineId;
  final String routineName;
  final DateTime completedAt;
  final int totalDurationSeconds;
  final List<String> productsUsed;
  final String skinConditionEmoji;
  final String? notes;
  final String? photoRelativePath;
  final int schemaVersion;
  final bool isDeleted;
  final DateTime updatedAt;

  const CompletionLogModel({
    required this.clientId,
    this.userId = 'default_user',
    required this.routineId,
    required this.routineName,
    required this.completedAt,
    required this.totalDurationSeconds,
    this.productsUsed = const [],
    this.skinConditionEmoji = '😊',
    this.notes,
    this.photoRelativePath,
    this.schemaVersion = 1,
    this.isDeleted = false,
    required this.updatedAt,
  });

  CompletionLogModel copyWith({
    String? clientId,
    String? userId,
    String? routineId,
    String? routineName,
    DateTime? completedAt,
    int? totalDurationSeconds,
    List<String>? productsUsed,
    String? skinConditionEmoji,
    String? notes,
    String? photoRelativePath,
    int? schemaVersion,
    bool? isDeleted,
    DateTime? updatedAt,
  }) {
    return CompletionLogModel(
      clientId: clientId ?? this.clientId,
      userId: userId ?? this.userId,
      routineId: routineId ?? this.routineId,
      routineName: routineName ?? this.routineName,
      completedAt: completedAt ?? this.completedAt,
      totalDurationSeconds: totalDurationSeconds ?? this.totalDurationSeconds,
      productsUsed: productsUsed ?? this.productsUsed,
      skinConditionEmoji: skinConditionEmoji ?? this.skinConditionEmoji,
      notes: notes ?? this.notes,
      photoRelativePath: photoRelativePath ?? this.photoRelativePath,
      schemaVersion: schemaVersion ?? this.schemaVersion,
      isDeleted: isDeleted ?? this.isDeleted,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'client_id': clientId,
      'user_id': userId,
      'routine_id': routineId,
      'routine_name': routineName,
      'completed_at': completedAt.toUtc().toIso8601String(),
      'total_duration_seconds': totalDurationSeconds,
      'products_used': productsUsed,
      'skin_condition_emoji': skinConditionEmoji,
      'notes': notes,
      'photo_relative_path': photoRelativePath,
      'schema_version': schemaVersion,
      'is_deleted': isDeleted,
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }

  factory CompletionLogModel.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now().toUtc();
    return CompletionLogModel(
      clientId: json['client_id'] as String? ?? '',
      userId: json['user_id'] as String? ?? 'default_user',
      routineId: json['routine_id'] as String? ?? '',
      routineName: json['routine_name'] as String? ?? '',
      completedAt: DateTime.tryParse(json['completed_at'] as String? ?? '')?.toUtc() ?? now,
      totalDurationSeconds: json['total_duration_seconds'] as int? ?? 0,
      productsUsed: (json['products_used'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      skinConditionEmoji: json['skin_condition_emoji'] as String? ?? '😊',
      notes: json['notes'] as String?,
      photoRelativePath: json['photo_relative_path'] as String?,
      schemaVersion: json['schema_version'] as int? ?? 1,
      isDeleted: json['is_deleted'] as bool? ?? false,
      updatedAt: DateTime.tryParse(json['updated_at'] as String? ?? '')?.toUtc() ?? now,
    );
  }

  @override
  List<Object?> get props => [
        clientId,
        userId,
        routineId,
        routineName,
        completedAt,
        totalDurationSeconds,
        productsUsed,
        skinConditionEmoji,
        notes,
        photoRelativePath,
        schemaVersion,
        isDeleted,
        updatedAt,
      ];
}
