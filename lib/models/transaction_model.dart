import 'package:flutter/foundation.dart';

import 'category_model.dart';
import 'transaction_type.dart';

/// 单笔账单基础记录实体，金额统一以整型分存储。
@immutable
class TransactionRecord {
  const TransactionRecord({
    this.id,
    required this.type,
    required this.amountCents,
    required this.categoryId,
    required this.note,
    required this.occurredAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final TransactionType type;
  final int amountCents;
  final int categoryId;
  final String note;
  final DateTime occurredAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  TransactionRecord copyWith({
    int? id,
    TransactionType? type,
    int? amountCents,
    int? categoryId,
    String? note,
    DateTime? occurredAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return TransactionRecord(
      id: id ?? this.id,
      type: type ?? this.type,
      amountCents: amountCents ?? this.amountCents,
      categoryId: categoryId ?? this.categoryId,
      note: note ?? this.note,
      occurredAt: occurredAt ?? this.occurredAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'type': type.dbValue,
      'amount_cents': amountCents,
      'category_id': categoryId,
      'note': note,
      'occurred_at': occurredAt.millisecondsSinceEpoch,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }

  factory TransactionRecord.fromMap(Map<String, Object?> map) {
    return TransactionRecord(
      id: map['id'] as int?,
      type: TransactionType.fromDb(map['type'] as String),
      amountCents: map['amount_cents'] as int,
      categoryId: map['category_id'] as int,
      note: (map['note'] as String?) ?? '',
      occurredAt: DateTime.fromMillisecondsSinceEpoch(map['occurred_at'] as int),
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
    );
  }
}

/// 账单及其关联两级分类的完整视图模型。
@immutable
class TransactionWithCategory {
  const TransactionWithCategory({
    required this.record,
    this.category,
    this.parentCategory,
  });

  final TransactionRecord record;
  final CategoryModel? category;
  final CategoryModel? parentCategory;

  /// 用于列表主标题的分类名称：若有小类则展示小类名，否则大类名。
  String get displayCategoryName => category?.name ?? '未分类';

  /// 父级大类名称（仅当选中小类且存在父级时非空）。
  String? get parentCategoryName => parentCategory?.name;

  /// 层级展示字符串（如 `餐饮美食 · 咖啡奶茶`）。
  String get fullCategoryPath {
    if (parentCategory != null && category != null) {
      return '${parentCategory!.name} · ${category!.name}';
    }
    return displayCategoryName;
  }

  String get effectiveIconKey =>
      category?.iconKey ?? parentCategory?.iconKey ?? 'category';

  int get effectiveColorValue =>
      category?.colorValue ?? parentCategory?.colorValue ?? 0xFFA89E94;
}

/// 按自然日合并后的当日账单分组。
@immutable
class DailyBillGroup {
  const DailyBillGroup({
    required this.date,
    required this.items,
    required this.totalExpenseCents,
    required this.totalIncomeCents,
  });

  final DateTime date;
  final List<TransactionWithCategory> items;
  final int totalExpenseCents;
  final int totalIncomeCents;
}
