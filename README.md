<div align="center">
  <img src="assets/icon/app_icon.png" width="96" height="96" alt="记账鸭 DuckCount 图标" />
  <h1>记账鸭（DuckCount）</h1>
  <p><strong>离线优先、奶油轻治愈现代风 Android 个人记账与多维统计应用</strong></p>
  <p>
    <code>v1.1.0</code> &nbsp;|&nbsp;
    <code>Flutter 3.50.1 · Material 3</code> &nbsp;|&nbsp;
    <code>Android 7.0+ (API 24–36)</code> &nbsp;|&nbsp;
    <code>纯本地 SQLite 存储</code>
  </p>
</div>

---

## ✨ 核心功能亮点

- **极简底栏三交互**：严格仅保留左侧**「账单」**、中间**「`+` 记一笔」**、右侧**「统计」**三大入口，高频操作单手一步触达。
- **两级收支分类与自由定制**：支出与收入各自内置精细的「大类 → 小类」双层结构（如餐饮包含早中晚餐、咖啡奶茶、零食水果、粮油调味等），支持在记账时或「分类管理」中随时新增、编辑与安全软归档自定义大小类（内置 40+ 圆润矢量图标与 16 色低饱和柔彩板）。
- **上下滚动日期/时刻选择器（`v1.1.0` 新增）**：点击记账抽屉时间胶囊由下往上弹出奶油滚轮弹窗——默认展示**左年 / 中月 / 右日**三列垂直滚轮并**将可选日期上限锁定至今天（禁止记未来账）**；点击下方「时刻」切换栏即可在同屏滑选「时 / 分」，上方同步显示「日期」支持点按切回，底部「取消 / 确认」全程常驻。
- **按天合并账单与备注搜索**：账单严格按时间从新到旧排序，同一自然日收支自动归并至圆角 Bento 卡片；右上角提供跨全历史的备注关键字模糊检索与高亮匹配展示。
- **多维度统计分析**：支持**周报、月报、年报与自定义区间**，配备平滑贝塞尔趋势曲线、可点击下钻二级小类的圆角环形占比图，以及月报专属 4 阶暖杏消费热力日历。
- **奶油轻治愈双主题 & 品牌设置栏**：支持「燕麦奶油纸」浅色、「台灯暖炭棕」深色与「跟随系统」三种外观；提供月度预算水滴进度条与 28dp 小鸭情绪微徽章；「小鸭设置」底部整合 App 图标、当前版本号及直达作者 [GitHub 主页](https://github.com/Project-Yi) 的快捷入口。

---

## 📸 界面与真机实拍预览

| 月度预算与同日合并账单（浅色） | 台灯暖炭棕（深色模式） | 统计分析与分类构成 |
| :---: | :---: | :---: |
| <img src="log/screenshots/09_bills_with_budget.png" width="230" alt="账单页" /> | <img src="log/screenshots/10_bills_dark.png" width="230" alt="深色模式" /> | <img src="log/screenshots/11_stats_donut_fixed.png" width="230" alt="统计分类环形图" /> |

| 上下滚动年月日（截至今天） | 时刻选择切换（时 / 分） | 设置页图标、版本与 GitHub 入口 |
| :---: | :---: | :---: |
| <img src="log/screenshots/15_datetime_picker_date.png" width="230" alt="日期滚轮" /> | <img src="log/screenshots/16_datetime_picker_time.png" width="230" alt="时刻滚轮" /> | <img src="log/screenshots/17_settings_about_github.png" width="230" alt="设置关于栏" /> |

---

## 📦 下载与安装（Releases）

请前往本仓库的 **[GitHub Releases](https://github.com/Project-Yi/DuckCount/releases)** 下载对应设备架构的 `.apk` 安装包（推荐优先下载 `arm64-v8a`）：

| 安装包文件名 | 适用设备架构 | 推荐程度 |
| :--- | :--- | :--- |
| `DuckCount-v1.1.0-arm64-v8a.apk` | 现代 64 位 ARM Android 手机（绝大部分在用机型） | **强烈推荐** |
| `DuckCount-v1.1.0-armeabi-v7a.apk` | 早期 32 位 ARM Android 老旧机型 | 按需下载 |
| `DuckCount-v1.1.0-x86_64.apk` | Android Studio / AVD x86_64 模拟器（如 `Pixel_10_API36`） | 模拟器测试专用 |

> **安装说明**：
> 1. 系统要求 **Android 7.0（API 24）及以上**，全部数据离线保存在手机本地，无需联网权限。
> 2. 首次侧载安装时，请根据系统安全弹窗提示开启对应应用/文件管理器的「允许安装未知来源应用」。
> 3. 当前个人开源 Release 使用工程默认调试签名（`debug` keystore）打包；若你自行拉取源码并用自定义 `.jks` 正式签名重新编译覆盖安装，请先卸载旧签名包。

---

## 🛠 技术栈与目录结构

- **核心框架**：Flutter `3.50.1` (Stable) · Dart `3.14.0` · `material_ui` & `cupertino_ui`
- **状态管理**：`flutter_riverpod` (`^2.6.1`)
- **本地存储**：`sqflite`（真实关系型 SQLite 表存储两级分类与收支流水） + `shared_preferences`（主题与月度预算持久化）
- **自绘图形**：纯原生 `CustomPaint` 绘制贝塞尔趋势折线、分段 `Path.arcTo` 圆角环形图、消费热力日历、小鸭手绘插画与 GitHub Octocat 矢量图标，无重型第三方图表包负担

```text
DuckCount/
├── android/                  # Android 原生工程、自适应图标资源与浏览器跳转通道
├── assets/icon/              # 品牌主视觉图标 (1024×1024)
├── docs/                     # 完整需求设计、架构模型、UI 适配、测试计划与迭代说明
├── integration_test/         # Android 真机/模拟器端到端集成测试
├── lib/
│   ├── data/                 # SQLite Helper、预置两级分类与仓储层
│   ├── models/               # 收支、分类、统计、设置数据模型
│   ├── providers/            # Riverpod 异步状态与数据版本刷新通知
│   ├── screens/              # 首页框架、账单、记一笔、备注搜索、统计、分类管理、设置
│   ├── services/             # 多维统计聚合与自适应分桶服务
│   ├── theme/                # 浅/深双色 Semantic Design Tokens 与等宽数字排版
│   ├── utils/                # 计算器状态机、日期边界工具、版本与外链工具
│   └── widgets/              # Bento 日账单卡片、上下滚轮日期选择器、键盘与自绘图表
├── log/                      # 缺陷闭环跟踪 (bug_tracker.md)、各轮测试日志与实机截图
├── test/                     # 单元测试、SQLite 持久化测试与 Widget 交互回归测试
├── UI设计风格.md              # 奶油轻治愈视觉规范（风格 B）
└── 开发环境说明文档.md         # 本地 CLI 构建与分发约束说明
```

---

## 🧪 本地运行、测试与打包

```powershell
# 1. 获取依赖（国内网络可先设置镜像环境变量 PUB_HOSTED_URL / FLUTTER_STORAGE_BASE_URL）
flutter pub get

# 2. 静态分析与单元 / 数据库 / Widget 测试
flutter analyze
flutter test

# 3. 连接真机或模拟器 (Pixel_10_API36) 运行端到端集成测试
flutter test integration_test/app_e2e_test.dart -d emulator-5554

# 4. 构建分架构 Release APK
flutter build apk --release --split-per-abi
```

> **Windows 中文目录构建提示**：如果本地仓库上层路径包含中文字符（如 `AI+软件工程\DuckCount`），Dart AOT `gen_snapshot.exe` 在 `build apk --release` 阶段可能因路径编码退出。可在 PowerShell 中先执行 `subst Z: "<你的DuckCount路径>"`，切入 `Z:\` 构建后再执行 `subst Z: /D` 解除映射即可顺利完成构建。

---

## 📚 工程文档与验证归档

本项目按完整软件工程周期保留了全部设计、测试与问题闭环资料：

- [需求与功能设计文档](docs/01_需求与功能设计文档.md)
- [架构与数据模型设计](docs/02_架构与数据模型设计.md)
- [UI 设计与规范适配说明](docs/03_UI设计适配说明.md)
- [测试计划与测试用例](docs/04_测试计划与测试用例.md)
- [迭代记录与版本说明](docs/05_迭代记录与版本说明.md)
- [Bug 跟踪与修复日志（BUG-001 ~ BUG-011）](log/bug_tracker.md)
- [多轮测试与验证记录](log/test_verification_log.md)

---

## 📤 仓库文件上传边界说明

为保证开源仓库整洁与安全，上传前已通过根目录 [`.gitignore`](.gitignore) 与 [`android/.gitignore`](android/.gitignore) 审核文件清单：

- **纳入 Git 仓库的文件**：完整源码 (`lib/`、`android/app/src/`、`test/`、`integration_test/`)、品牌与图标资源 (`assets/icon/`、`mipmap-*/`、`drawable*/`)、项目配置 (`pubspec.yaml`、`pubspec.lock`、`analysis_options.yaml`)、设计文档 (`docs/`、`UI设计风格.md`、`开发环境说明文档.md`)、测试日志与展示截图 (`log/`) 及本文档 (`README.md`)。
- **已自动排除、不上传至 Git 代码库的内容**：本地环境路径 (`android/local.properties`)、IDE 配置 (`.idea/`、`*.iml`)、编译与依赖缓存 (`build/`、`.dart_tool/`、`android/.gradle/`、`android/.kotlin/`、`android/.cxx/`、`.flutter-plugins-dependencies`)、签名密钥 (`*.keystore`、`*.jks`、`key.properties`) 以及大体积 `.apk` 编译产物（APK 统一托管在 GitHub Releases）。

---

## 👤 作者

GitHub 主页：[@Project-Yi](https://github.com/Project-Yi)
