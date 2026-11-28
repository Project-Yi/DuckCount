import 'dart:io';

import 'package:duck_count/data/database_helper.dart';
import 'package:duck_count/main.dart';
import 'package:duck_count/providers/providers.dart';
import 'package:duck_count/widgets/calculator_keypad.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('DuckCount Android E2E user journey', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    final dbDir = await getDatabasesPath();
    final testDbPath = p.join(dbDir, 'duck_count_e2e.db');
    final file = File(testDbPath);
    if (await file.exists()) {
      await file.delete();
    }

    final dbHelper = DatabaseHelper(dbPathOverride: testDbPath);
    addTearDown(() async {
      await dbHelper.close();
      if (await file.exists()) {
        await file.delete();
      }
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseHelperProvider.overrideWithValue(dbHelper),
        ],
        child: const DuckCountApp(),
      ),
    );
    await tester.pumpAndSettle();

    // 1. 初始空状态与底部 3 个导航交互校验
    expect(find.byKey(const ValueKey('nav_bills')), findsOneWidget);
    expect(find.byKey(const ValueKey('nav_add')), findsOneWidget);
    expect(find.byKey(const ValueKey('nav_stats')), findsOneWidget);
    expect(find.text('今天一分钱没花，狠狠夸一下自己！'), findsOneWidget);

    Future<void> tapKey(String keyLabel) async {
      await tester.tap(
        find.descendant(
          of: find.byType(CalculatorKeypad),
          matching: find.text(keyLabel),
        ),
      );
      await tester.pump();
    }

    // 2. 记第一笔支出：28.5 元 餐饮美食 -> 咖啡奶茶，并验证滑动日期/时刻弹窗，备注：燕麦拿铁
    await tester.tap(find.byKey(const ValueKey('nav_add')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('add_date_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('picker_wheel_year')), findsOneWidget);
    expect(find.byKey(const ValueKey('picker_wheel_month')), findsOneWidget);
    expect(find.byKey(const ValueKey('picker_wheel_day')), findsOneWidget);
    expect(find.byKey(const ValueKey('picker_switch_to_time')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('picker_switch_to_time')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('picker_switch_to_date')), findsOneWidget);
    expect(find.byKey(const ValueKey('picker_wheel_hour')), findsOneWidget);
    expect(find.byKey(const ValueKey('picker_wheel_minute')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('picker_switch_to_date')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('picker_confirm')));
    await tester.pumpAndSettle();

    await tapKey('2');
    await tapKey('8');
    await tapKey('.');
    await tapKey('5');
    await tester.tap(find.text('咖啡奶茶'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            (w.decoration?.hintText?.contains('备注') ?? false),
      ),
      '燕麦拿铁',
    );
    await tester.pumpAndSettle();

    final finishSave = find.text('完成并保存');
    if (finishSave.evaluate().isNotEmpty) {
      await tester.tap(finishSave);
    } else {
      await tapKey('保存');
    }
    await tester.pumpAndSettle();

    expect(find.text('咖啡奶茶'), findsOneWidget);
    expect(find.textContaining('燕麦拿铁'), findsOneWidget);

    // 3. 记第二笔同日收入：5000 元 工资薪水 -> 基本工资，备注：项目奖金
    await tester.tap(find.byKey(const ValueKey('nav_add')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('收入').last);
    await tester.pumpAndSettle();

    await tapKey('5');
    await tapKey('0');
    await tapKey('0');
    await tapKey('0');

    await tester.enterText(
      find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            (w.decoration?.hintText?.contains('备注') ?? false),
      ),
      '项目奖金',
    );
    await tester.pumpAndSettle();
    final finishSave2 = find.text('完成并保存');
    if (finishSave2.evaluate().isNotEmpty) {
      await tester.tap(finishSave2);
    } else {
      await tapKey('保存');
    }
    await tester.pumpAndSettle();

    expect(find.text('基本工资'), findsOneWidget);
    expect(find.textContaining('今天 · '), findsOneWidget);

    // 4. 校验设置关于栏后，创建自定义大类及小类，并设置月预算
    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pumpAndSettle();
    expect(find.text('v1.1.0'), findsOneWidget);
    expect(find.byKey(const ValueKey('settings_github_button')), findsOneWidget);
    await tester.tap(find.text('月度预算设置'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('¥3000'));
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('两级分类管理'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('新增大类'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '萌宠日常');
    await tester.tap(find.text('确认创建'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('萌宠日常'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('萌宠日常'), findsOneWidget);

    await tester.ensureVisible(find.text('小类').last);
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -150));
    await tester.pumpAndSettle();
    await tester.tap(find.text('小类').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '冻干零食');
    await tester.tap(find.text('确认创建'));
    await tester.pumpAndSettle();
    expect(find.text('冻干零食'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // 5. 右上角搜索备注「拿铁」
    await tester.tap(find.byKey(const ValueKey('bills_search_button')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '拿铁');
    await tester.pumpAndSettle();

    expect(find.text('共 1 笔匹配'), findsOneWidget);
    expect(find.text('咖啡奶茶'), findsOneWidget);
    expect(find.text('基本工资'), findsNothing);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // 6. 统计页面切换：月报 -> 滚动并展开大类 -> 周报 -> 年报 -> 自定义
    await tester.tap(find.byKey(const ValueKey('nav_stats')));
    await tester.pumpAndSettle();

    expect(find.text('统计分析'), findsOneWidget);

    final statsScrollable = find.descendant(
      of: find.byKey(const ValueKey('stats_list_view')),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('餐饮美食'),
      200,
      scrollable: statsScrollable,
    );
    await tester.pumpAndSettle();
    expect(find.text('餐饮美食'), findsOneWidget);

    await tester.tap(find.text('餐饮美食'));
    await tester.pumpAndSettle();
    expect(find.text('咖啡奶茶'), findsOneWidget);

    await tester.tap(find.text('周报'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('年报'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('自定义'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('修改区间'),
      -250,
      scrollable: statsScrollable,
    );
    expect(find.text('修改区间'), findsOneWidget);

    // 7. 切回账单页并切换深色模式校验无异常
    await tester.tap(find.byKey(const ValueKey('nav_bills')));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('暖炭深色'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
