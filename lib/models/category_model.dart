import 'package:flutter/foundation.dart';

import 'transaction_type.dart';

/// 两级分类实体：parentId 为 null 表示一级大类，否则为二级小类。
@immutable
class CategoryModel {
  const CategoryModel({
    this.id,
    required this.name,
    required this.type,
    this.parentId,
    required this.iconKey,
    required this.colorValue,
    this.sortOrder = 0,
    this.isSystem = false,
    this.isArchived = false,
  });

  final int? id;
  final String name;
  final TransactionType type;
  final int? parentId;
  final String iconKey;
  final int colorValue;
  final int sortOrder;
  final bool isSystem;
  final bool isArchived;

  bool get isTopLevel => parentId == null;

  CategoryModel copyWith({
    int? id,
    String? name,
    TransactionType? type,
    int? parentId,
    bool clearParentId = false,
    String? iconKey,
    int? colorValue,
    int? sortOrder,
    bool? isSystem,
    bool? isArchived,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      parentId: clearParentId ? null : (parentId ?? this.parentId),
      iconKey: iconKey ?? this.iconKey,
      colorValue: colorValue ?? this.colorValue,
      sortOrder: sortOrder ?? this.sortOrder,
      isSystem: isSystem ?? this.isSystem,
      isArchived: isArchived ?? this.isArchived,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'type': type.dbValue,
      'parent_id': parentId,
      'icon_key': iconKey,
      'color_value': colorValue,
      'sort_order': sortOrder,
      'is_system': isSystem ? 1 : 0,
      'is_archived': isArchived ? 1 : 0,
    };
  }

  factory CategoryModel.fromMap(Map<String, Object?> map) {
    return CategoryModel(
      id: map['id'] as int?,
      name: map['name'] as String,
      type: TransactionType.fromDb(map['type'] as String),
      parentId: map['parent_id'] as int?,
      iconKey: map['icon_key'] as String,
      colorValue: map['color_value'] as int,
      sortOrder: (map['sort_order'] as int?) ?? 0,
      isSystem: ((map['is_system'] as int?) ?? 0) == 1,
      isArchived: ((map['is_archived'] as int?) ?? 0) == 1,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is CategoryModel &&
        other.id == id &&
        other.name == name &&
        other.type == type &&
        other.parentId == parentId &&
        other.iconKey == iconKey &&
        other.colorValue == colorValue &&
        other.sortOrder == sortOrder &&
        other.isSystem == isSystem &&
        other.isArchived == isArchived;
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    type,
    parentId,
    iconKey,
    colorValue,
    sortOrder,
    isSystem,
    isArchived,
  );
}

/// 一级大类及其下属二级小类组合节点。
@immutable
class CategoryTreeNode {
  const CategoryTreeNode({
    required this.parent,
    required this.children,
  });

  final CategoryModel parent;
  final List<CategoryModel> children;
}
