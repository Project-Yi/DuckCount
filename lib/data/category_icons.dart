import 'package:material_ui/material_ui.dart';

/// 分类图标选项。
@immutable
class CategoryIconOption {
  const CategoryIconOption({
    required this.key,
    required this.label,
    required this.icon,
  });

  final String key;
  final String label;
  final IconData icon;
}

/// 静态常量图标与低饱和柔彩注册表（保障 Release tree-shaking 安全）。
class CategoryIcons {
  const CategoryIcons._();

  static const List<CategoryIconOption> options = [
    CategoryIconOption(key: 'restaurant', label: '餐饮', icon: Icons.restaurant_rounded),
    CategoryIconOption(key: 'ramen', label: '面食正餐', icon: Icons.ramen_dining_rounded),
    CategoryIconOption(key: 'cafe', label: '咖啡', icon: Icons.local_cafe_rounded),
    CategoryIconOption(key: 'bakery', label: '甜点烘焙', icon: Icons.bakery_dining_rounded),
    CategoryIconOption(key: 'icecream', label: '冷饮', icon: Icons.icecream_rounded),
    CategoryIconOption(key: 'lunch', label: '快餐外卖', icon: Icons.lunch_dining_rounded),
    CategoryIconOption(key: 'kitchen', label: '买菜粮油', icon: Icons.kitchen_rounded),
    CategoryIconOption(key: 'subway', label: '地铁公交', icon: Icons.directions_subway_rounded),
    CategoryIconOption(key: 'taxi', label: '打车', icon: Icons.local_taxi_rounded),
    CategoryIconOption(key: 'car', label: '养车加油', icon: Icons.directions_car_rounded),
    CategoryIconOption(key: 'flight', label: '差旅机票', icon: Icons.flight_rounded),
    CategoryIconOption(key: 'bike', label: '骑行', icon: Icons.pedal_bike_rounded),
    CategoryIconOption(key: 'shopping', label: '购物', icon: Icons.shopping_bag_rounded),
    CategoryIconOption(key: 'clothes', label: '服饰', icon: Icons.checkroom_rounded),
    CategoryIconOption(key: 'devices', label: '数码', icon: Icons.devices_rounded),
    CategoryIconOption(key: 'beauty', label: '美妆', icon: Icons.face_retouching_natural_rounded),
    CategoryIconOption(key: 'store', label: '日用百货', icon: Icons.storefront_rounded),
    CategoryIconOption(key: 'home', label: '居家房租', icon: Icons.home_rounded),
    CategoryIconOption(key: 'bolt', label: '水电燃气', icon: Icons.bolt_rounded),
    CategoryIconOption(key: 'wifi', label: '通讯宽带', icon: Icons.wifi_rounded),
    CategoryIconOption(key: 'cleaning', label: '家居清洁', icon: Icons.cleaning_services_rounded),
    CategoryIconOption(key: 'repair', label: '维修服务', icon: Icons.handyman_rounded),
    CategoryIconOption(key: 'movie', label: '电影演出', icon: Icons.movie_rounded),
    CategoryIconOption(key: 'celebration', label: '聚会', icon: Icons.celebration_rounded),
    CategoryIconOption(key: 'game', label: '游戏娱乐', icon: Icons.sports_esports_rounded),
    CategoryIconOption(key: 'fitness', label: '运动健身', icon: Icons.fitness_center_rounded),
    CategoryIconOption(key: 'travel', label: '旅行度假', icon: Icons.beach_access_rounded),
    CategoryIconOption(key: 'book', label: '书籍阅读', icon: Icons.menu_book_rounded),
    CategoryIconOption(key: 'school', label: '学习课程', icon: Icons.school_rounded),
    CategoryIconOption(key: 'subscription', label: '会员订阅', icon: Icons.subscriptions_rounded),
    CategoryIconOption(key: 'medical', label: '医疗就诊', icon: Icons.medical_services_rounded),
    CategoryIconOption(key: 'medication', label: '药品保健', icon: Icons.medication_rounded),
    CategoryIconOption(key: 'heart', label: '健康关爱', icon: Icons.favorite_rounded),
    CategoryIconOption(key: 'pets', label: '宠物', icon: Icons.pets_rounded),
    CategoryIconOption(key: 'gift', label: '红包礼金', icon: Icons.card_giftcard_rounded),
    CategoryIconOption(key: 'wallet', label: '工资钱包', icon: Icons.account_balance_wallet_rounded),
    CategoryIconOption(key: 'payments', label: '奖金补贴', icon: Icons.payments_rounded),
    CategoryIconOption(key: 'work', label: '兼职副业', icon: Icons.work_rounded),
    CategoryIconOption(key: 'trending', label: '理财收益', icon: Icons.trending_up_rounded),
    CategoryIconOption(key: 'savings', label: '储蓄利息', icon: Icons.savings_rounded),
    CategoryIconOption(key: 'refund', label: '退款返现', icon: Icons.autorenew_rounded),
    CategoryIconOption(key: 'star', label: '精选', icon: Icons.star_rounded),
    CategoryIconOption(key: 'category', label: '其他', icon: Icons.category_rounded),
  ];

  static final Map<String, IconData> _iconMap = {
    for (final option in options) option.key: option.icon,
  };

  static IconData resolve(String key) =>
      _iconMap[key] ?? Icons.category_rounded;

  /// 风格 B 同明度低饱和柔彩板（含设计规范 8 主色及和谐延展色）。
  static const List<int> paletteColorValues = [
    0xFFE8985E, // 烘焙暖橘（餐饮美食）
    0xFFD98296, // 草莓奶昔粉（饮品甜点）
    0xFF6E9BC5, // 雾霾晴蓝（交通出行）
    0xFF9B8AC4, // 淡薰衣草紫（购物消费）
    0xFF68A890, // 鼠尾草绿（居家日用）
    0xFFE2B857, // 鹅蛋奶油黄（娱乐社交）
    0xFF5EA3A3, // 浅海盐青（学习成长）
    0xFFD97B73, // 暖桃粉红（医疗健康）
    0xFF52A684, // 财务鼠尾草（工资收入）
    0xFFE07A5F, // 暖陶土橘
    0xFFC78E65, // 焦糖肉桂
    0xFF88A47E, // 抹茶鼠尾草
    0xFF7B9EB8, // 灰蓝海风
    0xFFB38CA8, // 玫瑰豆沙紫
    0xFFD6A16B, // 烤杏仁金
    0xFFA89E94, // 暖银摩卡灰
  ];
}
