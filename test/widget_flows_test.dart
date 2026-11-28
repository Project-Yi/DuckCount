import 'dart:io';

import 'package:duck_count/data/database_helper.dart';
import 'package:duck_count/main.dart';
import 'package:duck_count/providers/providers.dart';
import 'package:duck_count/theme/duck_theme.dart';
import 'package:duck_count/utils/app_info.dart';
import 'package:duck_count/widgets/duck_datetime_picker_sheet.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late DatabaseHelper testDbHelper;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    tempDir = await Directory.systemTemp.createTemp('duck_count_widget_');
    testDbHelper = DatabaseHelper(
      factory: databaseFactoryFfi,
      dbPathOverride: p.join(tempDir.path, 'widget_test.db'),
    );
  });

  tearDown(() async {
    await testDbHelper.close();
    if (await tempDir.exists()) {
      for (var i = 0; i < 5; i++) {
        try {
          await tempDir.delete(recursive: true);
          break;
        } on FileSystemException {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
      }
    }
  });

  /// 等待 sqflite_common_ffi 后台 isolate 完成异步读写，再驱动帧渲染与动画结束。
  Future<void> pumpRealAsync(WidgetTester tester, {int rounds = 5}) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
  }

  Widget buildTestApp() {
    return ProviderScope(
      overrides: [
        databaseHelperProvider.overrideWithValue(testDbHelper),
      ],
      child: const DuckCountApp(),
    );
  }

  testWidgets(
    'complete user flow: bottom nav (3 items), add/edit/delete bill, custom categories, note search, stats & dark mode',
    (tester) async {
      tester.view.physicalSize = const Size(412 * 3, 915 * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestApp());
      await pumpRealAsync(tester);

      // 1. 验证底部严格只有 3 个交互：账单 / 记一笔 / 统计
      expect(find.byKey(const ValueKey('nav_bills')), findsOneWidget);
      expect(find.byKey(const ValueKey('nav_add')), findsOneWidget);
      expect(find.byKey(const ValueKey('nav_stats')), findsOneWidget);
      expect(find.text('今天一分钱没花，狠狠夸一下自己！'), findsOneWidget);

      // 2. 点击中间「+ 记一笔」，录入 32.50 元 餐饮美食 -> 咖啡奶茶，备注：冰拿铁
      await tester.tap(find.byKey(const ValueKey('nav_add')));
      await pumpRealAsync(tester);

      await tester.tap(find.text('3'));
      await tester.tap(find.text('2'));
      await tester.tap(find.text('.'));
      await tester.tap(find.text('5'));
      await tester.tap(find.text('咖啡奶茶'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byWidgetPredicate(
          (w) =>
              w is TextField &&
              (w.decoration?.hintText?.contains('备注') ?? false),
        ),
        '冰拿铁',
      );
      await tester.pumpAndSettle();

      final finishSave = find.text('完成并保存');
      if (finishSave.evaluate().isNotEmpty) {
        await tester.tap(finishSave);
      } else {
        await tester.tap(find.text('保存'));
      }
      await pumpRealAsync(tester);

      expect(find.text('咖啡奶茶'), findsOneWidget);
      expect(find.textContaining('冰拿铁'), findsOneWidget);

      // 3. 再记一笔同日支出：18 元 交通出行 -> 地铁公交，备注：地铁通勤
      await tester.tap(find.byKey(const ValueKey('nav_add')));
      await pumpRealAsync(tester);

      await tester.tap(find.text('1'));
      await tester.tap(find.text('8'));
      await tester.tap(find.text('交通出行'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('地铁公交'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byWidgetPredicate(
          (w) =>
              w is TextField &&
              (w.decoration?.hintText?.contains('备注') ?? false),
        ),
        '地铁通勤',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('完成并保存'));
      await pumpRealAsync(tester);

      // 同一天合并显示在一个卡片内（日期头部只出现 1 次）
      expect(find.textContaining('今天 · '), findsOneWidget);
      expect(find.text('咖啡奶茶'), findsOneWidget);
      expect(find.text('地铁公交'), findsOneWidget);

      // 4. 点击账单行打开详情，先编辑备注再记一笔临时账单用于删除验证
      await tester.tap(find.text('地铁公交'));
      await tester.pumpAndSettle();
      expect(find.text('交通出行 · 地铁公交'), findsOneWidget);
      await tester.tap(find.text('编辑这笔账单'));
      await pumpRealAsync(tester);
      await tester.enterText(
        find.byWidgetPredicate(
          (w) =>
              w is TextField &&
              (w.decoration?.hintText?.contains('备注') ?? false),
        ),
        '早高峰地铁通勤',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('完成并保存'));
      await pumpRealAsync(tester);
      expect(find.textContaining('早高峰地铁通勤'), findsOneWidget);

      // 新增一笔临时账单并测试删除
      await tester.tap(find.byKey(const ValueKey('nav_add')));
      await pumpRealAsync(tester);
      await tester.tap(find.text('9'));
      await tester.enterText(
        find.byWidgetPredicate(
          (w) =>
              w is TextField &&
              (w.decoration?.hintText?.contains('备注') ?? false),
        ),
        '待删除测试项',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('完成并保存'));
      await pumpRealAsync(tester);
      expect(find.textContaining('待删除测试项'), findsOneWidget);

      await tester.tap(find.textContaining('待删除测试项'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('删除'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('确认删除'));
      await pumpRealAsync(tester);
      expect(find.textContaining('待删除测试项'), findsNothing);

      // 5. 测试自定义大类与小类管理
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('两级分类管理'));
      await pumpRealAsync(tester);

      await tester.tap(find.text('新增大类'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '萌宠养育');
      await tester.tap(find.text('确认创建'));
      await pumpRealAsync(tester);
      await tester.scrollUntilVisible(
        find.text('萌宠养育'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('萌宠养育'), findsOneWidget);

      await tester.ensureVisible(find.text('小类').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('小类').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '主食罐头');
      await tester.tap(find.text('确认创建'));
      await pumpRealAsync(tester);
      expect(find.text('主食罐头'), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await pumpRealAsync(tester);

      // 6. 点击右上角搜索图标，按备注搜索「拿铁」
      await tester.tap(find.byKey(const ValueKey('bills_search_button')));
      await pumpRealAsync(tester);

      await tester.enterText(find.byType(TextField), '拿铁');
      await pumpRealAsync(tester);

      expect(find.text('共 1 笔匹配'), findsOneWidget);
      expect(find.text('咖啡奶茶'), findsOneWidget);
      expect(find.text('地铁公交'), findsNothing);

      await tester.tap(find.byType(BackButton));
      await pumpRealAsync(tester);

      // 7. 切换到统计页，测试 周报 / 月报 / 年报 / 自定义，展开大类查看小类构成
      await tester.tap(find.byKey(const ValueKey('nav_stats')));
      await pumpRealAsync(tester);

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
      expect(find.text('交通出行'), findsOneWidget);

      await tester.tap(find.text('餐饮美食'));
      await tester.pumpAndSettle();
      expect(find.text('咖啡奶茶'), findsOneWidget);

      await tester.tap(find.text('周报'));
      await pumpRealAsync(tester);
      await tester.tap(find.text('年报'));
      await pumpRealAsync(tester);
      await tester.tap(find.text('自定义'));
      await pumpRealAsync(tester);
      await tester.scrollUntilVisible(
        find.text('修改区间'),
        -250,
        scrollable: statsScrollable,
      );
      expect(find.text('修改区间'), findsOneWidget);

      // 8. 切回账单页，打开设置并切换暖炭深色模式检查无渲染异常
      await tester.tap(find.byKey(const ValueKey('nav_bills')));
      await pumpRealAsync(tester);
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('暖炭深色'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() => testDbHelper.close());
    },
  );

  testWidgets(
    'compact screen (360x640) add transaction sheet renders without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(360 * 2, 640 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestApp());
      await pumpRealAsync(tester);

      await tester.tap(find.byKey(const ValueKey('nav_add')));
      await pumpRealAsync(tester);

      expect(find.text('保存'), findsOneWidget);
      final addDateBtn = find.byKey(const ValueKey('add_date_button'));
      await tester.ensureVisible(addDateBtn);
      await tester.pumpAndSettle();
      await tester.tap(addDateBtn);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('picker_wheel_year')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('picker_switch_to_time')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('picker_wheel_hour')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('picker_cancel')));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      expect(find.text(AppInfo.versionLabel), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() => testDbHelper.close());
    },
  );

  testWidgets(
    'sliding DateTime wheel picker toggles between date and time with persistent actions, and Settings footer opens GitHub',
    (tester) async {
      tester.view.physicalSize = const Size(412 * 3, 915 * 3);
      tester.view.devicePixelRatio = 3.0;

      final recordedUrls = <String>[];
      const channel = MethodChannel('com.duckcount.duck_count/browser');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'openUrl') {
          final args = call.arguments as Map<Object?, Object?>;
          recordedUrls.add(args['url'] as String);
          return true;
        }
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestApp());
      await pumpRealAsync(tester);

      // 1. 打开记一笔并点击日期胶囊，校验左年/中月/右日滚轮、下方时刻栏、常驻取消/确认
      await tester.tap(find.byKey(const ValueKey('nav_add')));
      await pumpRealAsync(tester);

      await tester.tap(find.byKey(const ValueKey('add_date_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('picker_wheel_year')), findsOneWidget);
      expect(find.byKey(const ValueKey('picker_wheel_month')), findsOneWidget);
      expect(find.byKey(const ValueKey('picker_wheel_day')), findsOneWidget);
      expect(find.byKey(const ValueKey('picker_switch_to_time')), findsOneWidget);
      expect(find.byKey(const ValueKey('picker_cancel')), findsOneWidget);
      expect(find.byKey(const ValueKey('picker_confirm')), findsOneWidget);

      // 2. 点击下方「时刻」切换：上方显示「日期」栏，下方切为时/分滚轮，取消/确认仍在
      await tester.tap(find.byKey(const ValueKey('picker_switch_to_time')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('picker_switch_to_date')), findsOneWidget);
      expect(find.byKey(const ValueKey('picker_wheel_hour')), findsOneWidget);
      expect(find.byKey(const ValueKey('picker_wheel_minute')), findsOneWidget);
      expect(find.byKey(const ValueKey('picker_cancel')), findsOneWidget);
      expect(find.byKey(const ValueKey('picker_confirm')), findsOneWidget);

      // 3. 点击上方「日期」切回：下方重新出现「时刻」栏
      await tester.tap(find.byKey(const ValueKey('picker_switch_to_date')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('picker_wheel_year')), findsOneWidget);
      expect(find.byKey(const ValueKey('picker_switch_to_time')), findsOneWidget);

      // 4. 点取消保留原日期
      await tester.tap(find.byKey(const ValueKey('picker_cancel')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('add_date_button')),
          matching: find.textContaining('今天'),
        ),
        findsOneWidget,
      );

      // 5. 再次打开并上/下滑动年份滚轮后确认，日期胶囊应更新
      await tester.tap(find.byKey(const ValueKey('add_date_button')));
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const ValueKey('picker_wheel_year')),
        const Offset(0, 60),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('picker_confirm')));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const ValueKey('add_date_button')),
          matching: find.textContaining('今天'),
        ),
        findsNothing,
      );

      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      // 6. 打开设置校验 App 图标、版本号 v1.1.0 以及 GitHub 主页跳转
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();

      expect(find.text(AppInfo.versionLabel), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(Image),
        ),
        findsOneWidget,
      );
      final githubBtn = find.byKey(const ValueKey('settings_github_button'));
      expect(githubBtn, findsOneWidget);
      await tester.tap(githubBtn);
      await tester.pumpAndSettle();

      expect(recordedUrls, [AppInfo.githubUrl]);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() => testDbHelper.close());
    },
  );

  testWidgets(
    'setting monthly budget from Hero card via TextField and saving triggers zero assertion errors',
    (tester) async {
      tester.view.physicalSize = const Size(412 * 3, 915 * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestApp());
      await pumpRealAsync(tester);

      await tester.tap(find.text('设置月度预算，温柔掌控花销节奏'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '200');
      await tester.pumpAndSettle();
      await tester.tap(find.text('保存'));
      await pumpRealAsync(tester);

      expect(find.text('预算 ¥200.00'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() => testDbHelper.close());
    },
  );

  testWidgets(
    'DuckDateTimePickerSheet caps selectable date at today and cascades clamping safely',
    (tester) async {
      DateTime? confirmedDate;
      await tester.pumpWidget(
        MaterialApp(
          theme: DuckTheme.light(),
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  confirmedDate = await showDuckDateTimePickerSheet(
                    context,
                    initialDateTime: DateTime(2026, 11, 29, 14, 30),
                    maxDate: DateTime(2026, 11, 29),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      // 1. 当前年份为 2026、当前月 11 月、当前日 29 日，未来年份/月份/日期不可选
      expect(find.text('2026年'), findsOneWidget);
      expect(find.text('2027年'), findsNothing);
      expect(find.text('11月'), findsOneWidget);
      expect(find.text('12月'), findsNothing);
      expect(find.text('29日'), findsOneWidget);
      expect(find.text('30日'), findsNothing);

      // 2. 往下滑动年份回到 2025 年，12 月与 30 日解锁；选中 2025-12-31 再滑回 2026 年，自动级联钳位到 2026-11-29
      await tester.drag(
        find.byKey(const ValueKey('picker_wheel_year')),
        const Offset(0, 60),
      );
      await tester.pumpAndSettle();

      await tester.drag(
        find.byKey(const ValueKey('picker_wheel_month')),
        const Offset(0, -60),
      );
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const ValueKey('picker_wheel_day')),
        const Offset(0, -120),
      );
      await tester.pumpAndSettle();

      // 回到 2026 年，不应越界报错，确认后不晚于 2026-11-29
      await tester.drag(
        find.byKey(const ValueKey('picker_wheel_year')),
        const Offset(0, -60),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('picker_confirm')));
      await tester.pumpAndSettle();

      expect(confirmedDate, isNotNull);
      expect(
        confirmedDate!.isAfter(DateTime(2026, 11, 29, 23, 59)),
        isFalse,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
