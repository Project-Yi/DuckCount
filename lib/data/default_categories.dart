import '../models/transaction_type.dart';

/// 预设两级分类初始化模板。
class DefaultCategorySeed {
  const DefaultCategorySeed({
    required this.name,
    required this.iconKey,
    required this.colorValue,
    this.children = const [],
  });

  final String name;
  final String iconKey;
  final int colorValue;
  final List<DefaultCategorySeed> children;
}

class DefaultCategories {
  const DefaultCategories._();

  static const List<DefaultCategorySeed> expenseSeeds = [
    DefaultCategorySeed(
      name: '餐饮美食',
      iconKey: 'restaurant',
      colorValue: 0xFFE8985E,
      children: [
        DefaultCategorySeed(name: '早中晚餐', iconKey: 'ramen', colorValue: 0xFFE8985E),
        DefaultCategorySeed(name: '咖啡奶茶', iconKey: 'cafe', colorValue: 0xFFD98296),
        DefaultCategorySeed(name: '零食水果', iconKey: 'icecream', colorValue: 0xFFE2B857),
        DefaultCategorySeed(name: '粮油调味', iconKey: 'kitchen', colorValue: 0xFF68A890),
        DefaultCategorySeed(name: '聚餐外卖', iconKey: 'lunch', colorValue: 0xFFE07A5F),
      ],
    ),
    DefaultCategorySeed(
      name: '饮品甜点',
      iconKey: 'cafe',
      colorValue: 0xFFD98296,
      children: [
        DefaultCategorySeed(name: '奶茶果茶', iconKey: 'cafe', colorValue: 0xFFD98296),
        DefaultCategorySeed(name: '精品咖啡', iconKey: 'cafe', colorValue: 0xFFC78E65),
        DefaultCategorySeed(name: '烘焙甜品', iconKey: 'bakery', colorValue: 0xFFE8985E),
        DefaultCategorySeed(name: '冰淇淋', iconKey: 'icecream', colorValue: 0xFFE2B857),
      ],
    ),
    DefaultCategorySeed(
      name: '交通出行',
      iconKey: 'subway',
      colorValue: 0xFF6E9BC5,
      children: [
        DefaultCategorySeed(name: '地铁公交', iconKey: 'subway', colorValue: 0xFF6E9BC5),
        DefaultCategorySeed(name: '打车网约', iconKey: 'taxi', colorValue: 0xFF7B9EB8),
        DefaultCategorySeed(name: '加油停车', iconKey: 'car', colorValue: 0xFF5EA3A3),
        DefaultCategorySeed(name: '高铁机票', iconKey: 'flight', colorValue: 0xFF9B8AC4),
        DefaultCategorySeed(name: '共享单车', iconKey: 'bike', colorValue: 0xFF68A890),
      ],
    ),
    DefaultCategorySeed(
      name: '购物消费',
      iconKey: 'shopping',
      colorValue: 0xFF9B8AC4,
      children: [
        DefaultCategorySeed(name: '服饰鞋包', iconKey: 'clothes', colorValue: 0xFF9B8AC4),
        DefaultCategorySeed(name: '数码电器', iconKey: 'devices', colorValue: 0xFF6E9BC5),
        DefaultCategorySeed(name: '美妆护肤', iconKey: 'beauty', colorValue: 0xFFD98296),
        DefaultCategorySeed(name: '日用百货', iconKey: 'store', colorValue: 0xFFE8985E),
      ],
    ),
    DefaultCategorySeed(
      name: '居家日用',
      iconKey: 'home',
      colorValue: 0xFF68A890,
      children: [
        DefaultCategorySeed(name: '房租物业', iconKey: 'home', colorValue: 0xFF68A890),
        DefaultCategorySeed(name: '水电燃气', iconKey: 'bolt', colorValue: 0xFFE2B857),
        DefaultCategorySeed(name: '话费宽带', iconKey: 'wifi', colorValue: 0xFF6E9BC5),
        DefaultCategorySeed(name: '家居清洁', iconKey: 'cleaning', colorValue: 0xFF5EA3A3),
        DefaultCategorySeed(name: '维修家政', iconKey: 'repair', colorValue: 0xFFC78E65),
      ],
    ),
    DefaultCategorySeed(
      name: '娱乐社交',
      iconKey: 'celebration',
      colorValue: 0xFFE2B857,
      children: [
        DefaultCategorySeed(name: '电影演出', iconKey: 'movie', colorValue: 0xFFE2B857),
        DefaultCategorySeed(name: '聚会请客', iconKey: 'celebration', colorValue: 0xFFE8985E),
        DefaultCategorySeed(name: '游戏充值', iconKey: 'game', colorValue: 0xFF9B8AC4),
        DefaultCategorySeed(name: '运动健身', iconKey: 'fitness', colorValue: 0xFF68A890),
        DefaultCategorySeed(name: '旅游度假', iconKey: 'travel', colorValue: 0xFF5EA3A3),
      ],
    ),
    DefaultCategorySeed(
      name: '学习成长',
      iconKey: 'school',
      colorValue: 0xFF5EA3A3,
      children: [
        DefaultCategorySeed(name: '书籍资料', iconKey: 'book', colorValue: 0xFF5EA3A3),
        DefaultCategorySeed(name: '课程培训', iconKey: 'school', colorValue: 0xFF6E9BC5),
        DefaultCategorySeed(name: '软件订阅', iconKey: 'subscription', colorValue: 0xFF9B8AC4),
      ],
    ),
    DefaultCategorySeed(
      name: '医疗健康',
      iconKey: 'medical',
      colorValue: 0xFFD97B73,
      children: [
        DefaultCategorySeed(name: '门诊挂号', iconKey: 'medical', colorValue: 0xFFD97B73),
        DefaultCategorySeed(name: '药品保健', iconKey: 'medication', colorValue: 0xFFE07A5F),
        DefaultCategorySeed(name: '体检护理', iconKey: 'heart', colorValue: 0xFFD98296),
      ],
    ),
    DefaultCategorySeed(
      name: '其他支出',
      iconKey: 'category',
      colorValue: 0xFFA89E94,
      children: [
        DefaultCategorySeed(name: '红包礼金', iconKey: 'gift', colorValue: 0xFFD97B73),
        DefaultCategorySeed(name: '宠物养护', iconKey: 'pets', colorValue: 0xFFD6A16B),
        DefaultCategorySeed(name: '临时杂项', iconKey: 'category', colorValue: 0xFFA89E94),
      ],
    ),
  ];

  static const List<DefaultCategorySeed> incomeSeeds = [
    DefaultCategorySeed(
      name: '工资薪水',
      iconKey: 'wallet',
      colorValue: 0xFF52A684,
      children: [
        DefaultCategorySeed(name: '基本工资', iconKey: 'wallet', colorValue: 0xFF52A684),
        DefaultCategorySeed(name: '绩效奖金', iconKey: 'payments', colorValue: 0xFFE2B857),
        DefaultCategorySeed(name: '加班补贴', iconKey: 'star', colorValue: 0xFF68A890),
        DefaultCategorySeed(name: '年终奖', iconKey: 'celebration', colorValue: 0xFFE8985E),
      ],
    ),
    DefaultCategorySeed(
      name: '兼职副业',
      iconKey: 'work',
      colorValue: 0xFF5EA3A3,
      children: [
        DefaultCategorySeed(name: '外包项目', iconKey: 'work', colorValue: 0xFF5EA3A3),
        DefaultCategorySeed(name: '自媒体收益', iconKey: 'star', colorValue: 0xFFE07A5F),
        DefaultCategorySeed(name: '稿费讲课', iconKey: 'book', colorValue: 0xFF6E9BC5),
      ],
    ),
    DefaultCategorySeed(
      name: '理财收益',
      iconKey: 'trending',
      colorValue: 0xFFE2B857,
      children: [
        DefaultCategorySeed(name: '基金股票', iconKey: 'trending', colorValue: 0xFFE2B857),
        DefaultCategorySeed(name: '银行利息', iconKey: 'savings', colorValue: 0xFF68A890),
        DefaultCategorySeed(name: '房租分红', iconKey: 'home', colorValue: 0xFF5EA3A3),
      ],
    ),
    DefaultCategorySeed(
      name: '人情往来',
      iconKey: 'gift',
      colorValue: 0xFFD98296,
      children: [
        DefaultCategorySeed(name: '红包礼金', iconKey: 'gift', colorValue: 0xFFD98296),
        DefaultCategorySeed(name: '报销回款', iconKey: 'payments', colorValue: 0xFF6E9BC5),
        DefaultCategorySeed(name: '退税补贴', iconKey: 'savings', colorValue: 0xFF52A684),
      ],
    ),
    DefaultCategorySeed(
      name: '其他收入',
      iconKey: 'refund',
      colorValue: 0xFF6E9BC5,
      children: [
        DefaultCategorySeed(name: '二手闲置', iconKey: 'store', colorValue: 0xFF9B8AC4),
        DefaultCategorySeed(name: '退款返现', iconKey: 'refund', colorValue: 0xFF6E9BC5),
        DefaultCategorySeed(name: '意外之财', iconKey: 'star', colorValue: 0xFFE8985E),
      ],
    ),
  ];

  static List<DefaultCategorySeed> seedsFor(TransactionType type) {
    return type == TransactionType.expense ? expenseSeeds : incomeSeeds;
  }
}
