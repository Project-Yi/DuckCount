# 记账鸭（DuckCount）测试与验证日志

---

## 环境基线
- **开发主机**：Windows 11
- **Flutter / Dart**：Flutter 3.50.1 (stable) / Dart 3.14.0
- **目标设备**：Android Emulator `Pixel_10_API36` (API 36)

---

## 第 1 轮：静态分析、单元测试与 Widget 测试（修复 BUG-001 ~ BUG-005 后复测）

- **执行时间**：2026-11-28 22:25
- **执行命令**：
  - `flutter analyze`
  - `flutter test`（Windows 宿主机测试环境使用本地 `sqlite3.dll` 映射以运行真实 SQLite `sqflite_common_ffi`）
- **结果汇总**：
  - `flutter analyze`：**No issues found!**（0 error / 0 warning / 0 info）
  - `flutter test`：**13 / 13 全部通过**（`calculator_logic_test` 4 项、`database_and_repository_test` 4 项、`statistics_service_test` 3 项、`widget_flows_test` 2 项）。

---

## 第 2 轮：Android 模拟器 E2E 集成测试、真机人工巡检与 BUG-006 ~ BUG-011 闭环

- **真机测试中发现并修复的问题**：
  - 构建阶段解决 BUG-006（非 ASCII 路径检查）、BUG-007（Kotlin 增量缓存）、BUG-008（移除 `shared_preferences_android` 2.5.x 引入的 `:jni` CMake 依赖）。
  - 真机交互巡检发现并修复 BUG-009（预算弹窗 Gboard 软键盘输入保存后 `_dependents.isEmpty` 断言崩溃，重构 `_BudgetDialog` 为独立 `StatefulWidget` 并在 `MaterialApp` 仅 `select` 监听 `themeMode`，补充自动化回归用例）。
  - 真机截图目视巡检发现并修复 BUG-010（Impeller 下环形图超过 180° 扇区缺口不对称，改为分段 `Path.arcTo`）。
  - Release 打包阶段解决 BUG-011（`gen_snapshot.exe` 中文父路径限制，采用 `subst` 临时盘符映射至 `DuckCount` 打包）。
- **最终回归验证命令与结果（在所有代码修改完成后执行）**：
  - `flutter analyze`：**No issues found!**
  - `flutter test`：**14 / 14 全部通过**（新增 `setting monthly budget from Hero card via TextField and saving triggers zero assertion errors` 回归用例）。
  - `flutter test integration_test/app_e2e_test.dart -d emulator-5554`：**00:28 +1: All tests passed!**（真机跑通空状态、支出/收入记账、备注、¥3000 预算、自定义两级分类新增、备注搜索、统计月/周/年/自定义及小类展开、深色模式）。
  - `flutter build apk --release --split-per-abi`（经临时盘符映射 `DuckCount`）：**构建成功**（图标 tree-shaking 正常，`MaterialIcons` 缩减 99.2%），产物位于 `build\app\outputs\flutter-apk\`：
    - `app-arm64-v8a-release.apk`（18,930,026 bytes / 18.1 MB）
    - `app-armeabi-v7a-release.apk`（16,844,900 bytes / 16.1 MB）
    - `app-x86_64-release.apk`（20,247,361 bytes / 19.3 MB）
- **真机视觉截图留档目录**（`log/screenshots/`）：
  - `01_add_sheet.png`：记一笔抽屉（5×2 大类 + 联动二级小类 + 时间备注 + 奶油键盘）
  - `02_add_note_keyboard.png`：系统软键盘弹出态（无溢出，显示“收起键盘继续算金额 / 完成并保存”）
  - `02b_bills_one.png`：记一笔后账单首页与温柔保存提示
  - `04_search.png` / `04b_search_matched.png`：备注搜索空态小鸭插画与搜索关键字高亮命中页
  - `05_stats_month_top.png` / `06_stats_month_detail.png` / `07_stats_week.png` / `11_stats_donut_fixed.png` / `12_stats_custom.png`：统计月报、展开二级小类、热力日历、周报曲线、自定义区间与修复后对称环形图
  - `08_category_manage.png`：两级分类管理页
  - `09_bills_with_budget.png`：多笔账单同日合并卡片 + 79% 预算进度条与状态胶囊
  - `10_bills_dark.png`：台灯暖炭棕深色模式账单页
  - `13_release_smoke.png`：Release 包（`app-x86_64-release.apk`）冷启动首页冒烟截图

---

## 第 3 轮：Release 安装包冒烟验证与后台模拟器环境清理

- **执行时间**：2026-11-28 23:20
- **验证内容与结果**：
  - 将 `build\app\outputs\flutter-apk\app-x86_64-release.apk` 通过 `adb install -r` 安装到 `Pixel_10_API36`（`emulator-5554`）并冷启动验证，应用正常运行且首页渲染无异常（留档：`log/screenshots/13_release_smoke.png`）。
  - 复跑 `flutter test integration_test/app_e2e_test.dart -d emulator-5554`：**00:28 +1: All tests passed!**
- **关于宿主机桌面未见模拟器窗口的说明**：
  - 本开发环境代理的后台守护命令启动 `emulator.exe` / `qemu-system-x86_64.exe` 时窗口句柄被隐藏（`MainWindowHandle = 0`），模拟器虽在后台完整启动、运行渲染并可通过 `adb screencap` 截屏和跑通 E2E 测试，但不会弹出可见桌面窗口。
  - 验收结束后已通过 `adb -s emulator-5554 emu kill` 正常关闭后台模拟器并释放 `Pixel_10_API36` AVD 锁，避免阻塞用户在本地桌面手动启动可见模拟器窗口。

---

## 第 4 轮：v1.0.1 品牌自适应图标、启动过渡背景改造与实机桌面对照验证

- **执行时间**：2026-11-28 23:35
- **验证内容与结果**：
  - `flutter analyze`：**No issues found!**（2.4s）
  - `flutter build apk --release --split-per-abi`（经临时 `subst` 盘符）：**构建成功**，产出刷新为：
    - `app-arm64-v8a-release.apk`（19,143,678 bytes / 18.3MB）
    - `app-armeabi-v7a-release.apk`（17,058,552 bytes / 16.3MB）
    - `app-x86_64-release.apk`（20,461,013 bytes / 19.5MB）
  - 已将新版 `app-x86_64-release.apk` 安装到用户正在运行的 `Pixel_10_API36`（`emulator-5554`），Pixel Launcher 应用抽屉内**「记账鸭」**自适应圆形裁剪饱满无裁切（留档：`log/screenshots/14_launcher_icon.png`）；随后冷启动进入首页，Logcat `AndroidRuntime:E` 零异常。

---

## 第 5 轮：v1.1.0 上下滚动日期时刻选择器、设置关于栏与真机全链路复测

- **执行时间**：2026-11-29 00:25
- **新增实现与验证命令**：
  - `flutter analyze`：**No issues found!**（2.4s）
  - `flutter test`：**16 / 16 全部通过**（`00:18 +16: All tests passed!`，包含 `360×640` 紧凑屏下滑动选择器与设置页零溢出、`DuckDateTimePickerSheet` 左年/中月/右日切换时刻及日期上限锁定今天与级联钳位校验、`SettingsSheet` 展示 `v1.1.0` 与模拟通道调用 `https://github.com/Project-Yi`）。
  - `flutter test integration_test/app_e2e_test.dart -d emulator-5554`：**00:29 +1: All tests passed!**（真机实测通过日期/时刻模式来回切换确认及设置页关于栏检查）。
  - `flutter build apk --release --split-per-abi`（经临时 `subst` 盘符）：**构建成功**，产出：
    - `app-arm64-v8a-release.apk`（19,337,158 bytes / 18.4MB）
    - `app-armeabi-v7a-release.apk`（17,219,264 bytes / 16.4MB）
    - `app-x86_64-release.apk`（20,654,493 bytes / 19.7MB）
- **真机交互与视觉巡检结果**：
  - 将新版 `app-x86_64-release.apk` 覆盖安装至 `Pixel_10_API36`（`emulator-5554`）：
  - `15_datetime_picker_date.png`：默认显示左年/中月/右日垂直滚轮且截止到当天（`2026年11月29日`，不可选明天），下方展示「时刻」切换条，底部常驻「取消 / 确认」。
  - `16_datetime_picker_time.png`：点击「时刻」后上方显示「日期」切换条、下方切为「时 / 分」垂直滚轮，底部「取消 / 确认」位置不变。
  - `17_settings_about_github.png`：设置抽屉底部展示品牌图标、`v1.1.0` 徽章及 GitHub Octocat 图标；实机点击 GitHub 图标成功拉起 `com.android.chrome`（`FirstRunActivity`），Logcat `AndroidRuntime:E` 零异常。
