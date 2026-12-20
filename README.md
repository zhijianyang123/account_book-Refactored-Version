<p align="center">
  <img src="docs/logo.png" width="128" height="128" alt="知简记账 Logo" />
</p>

<h1 align="center">知简记账 · Zhijian Ledger</h1>

<p align="center">
  A clean, ad-free, offline-first open-source personal finance & ledger app built with Flutter.<br/>
  知简记账是一款免费、无广告、纯本地离线存储的极简开源记账应用，聚焦高效记账、清晰统计与预算管理。
</p>

<p align="center">
  <a href="https://github.com/zhijianyang123/account_book-Refactored-Version/releases">
    <img src="https://img.shields.io/github/v/release/zhijianyang123/account_book-Refactored-Version?style=flat-square&label=version" alt="Latest Release" />
  </a>
  <a href="https://github.com/zhijianyang123/account_book-Refactored-Version/stargazers">
    <img src="https://img.shields.io/github/stars/zhijianyang123/account_book-Refactored-Version?style=flat-square&logo=github" alt="Stars" />
  </a>
  <a href="https://github.com/zhijianyang123/account_book-Refactored-Version/releases">
    <img src="https://img.shields.io/github/downloads/zhijianyang123/account_book-Refactored-Version/total?style=flat-square" alt="Downloads" />
  </a>
  <img src="https://img.shields.io/badge/platform-Android-3DDC84?style=flat-square&logo=android&logoColor=white" alt="Android" />
  <img src="https://img.shields.io/badge/Flutter-3.x-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Dart-3.11-0175C2?style=flat-square&logo=dart&logoColor=white" alt="Dart" />
  <img src="https://img.shields.io/badge/Offline-100%25%20Local-34A853?style=flat-square" alt="Offline" />
</p>

<p align="center">
  <a href="https://github.com/zhijianyang123/account_book-Refactored-Version/releases/latest">下载安装包</a> ·
  <a href="CHANGELOG.md">更新日志</a> ·
  <a href="#功能特性">功能特性</a> ·
  <a href="#技术栈">技术栈</a> ·
  <a href="#构建与安装">构建与安装</a>
</p>

---

## 目录

- **产品**：[概要](#概要) · [功能特性](#功能特性) · [更新日志](CHANGELOG.md)
- **开发者**：[技术栈](#技术栈) · [项目结构](#项目结构) · [构建与安装](#构建与安装) · [隐私与安全](#隐私与安全)

---

## 概要

**厌倦了臃肿的金融推广、开屏广告和强制云端登录？**

**知简记账** 坚持 **100% 本地离线存储**，所有账目、分类与预算数据均保存在设备本地 SQLite 数据库中，不收集任何个人财务数据，不接入第三方统计或广告 SDK。支持 JSON / CSV 完整导入导出，数据完全由你自己掌控。

| 项目 | 说明 |
| --- | --- |
| 应用名称 | 知简记账（Zhijian Ledger） |
| 当前版本 | `v3.0.0` |
| 支持架构 | `arm64-v8a`（主流真机推荐）/ `armeabi-v7a`（32 位设备） |
| 数据存储 | 本地 SQLite（离线可用，支持 JSON / CSV 导入导出） |
| 界面语言 | 简体中文 · English |

---

## 功能特性

### 1. 悬浮式双层交互与高对比度卡片
- 顶部信息栏与底部导航胶囊采用统一的悬浮圆角卡片设计，列表内容从上方自然滑过不截断。
- 纯白画布搭配柔和浅灰卡片与高对比度文字，支持浅色 / 深色模式与自定义收支主题色。

### 2. 极速记一笔
- **5 列紧凑分类网格**：一屏直观展示分类、日期与备注，减少滚动操作。
- **内置计算器键盘**：支持金额加减乘除实时计算，支持「保存并继续记一笔」。
- **平铺式年月日滑动日期选择**：年 / 月 / 日三行横向平铺滑动，点击即选中并自动居中。

### 3. 可视化统计与预算执行
- 支持按 **周 / 月 / 年** 切换统计维度。
- **交互式饼图**：点击扇区高亮并在环形中心直接展示分类名称、金额与占比；点击图例可一键跳转对应分类明细。
- **交互式趋势折线图**：手指滑动即可查看具体日期或月份的收入与支出明细。
- **预算进度前置**：预算执行卡片紧邻收支分布展示，超支状态一目了然。

### 4. 多维搜索与快捷筛选胶囊
- 搜索页内置 **本周、本月大额（≥¥100）、仅支出、未分类** 等高频快捷筛选胶囊。
- 支持按关键词、收支类型、分类、金额区间、日期范围组合筛选，并可将常用条件保存为书签一键复用。

### 5. 本地数据导入与导出
- 支持 JSON 完整备份与 CSV 表格导出，导入前提供可视化预览与校验，换机迁移安全可控。

---

## 开发者指南

### 技术栈

| 类别 | 技术选型 |
| --- | --- |
| 框架与语言 | Flutter 3 · Dart `^3.11.0` |
| 状态管理 | `provider` |
| 本地数据库 | `sqflite`（SQLite） |
| 图表可视化 | `fl_chart` |
| 国际化 | `flutter_localizations` + `intl` |
| 文件选择与导入导出 | `file_picker` + 自定义 JSON/CSV 编解码 |

### 项目结构

```text
account_new/
├── android/                         # Android 原生工程配置与启动图标
├── ios/                             # iOS 原生工程配置与启动图标
├── docs/
│   └── logo.png                     # README 顶部应用图标
├── lib/
│   ├── app.dart                     # 应用根组件与主题/多语言配置
│   ├── main.dart                    # 入口与 Provider 注入
│   ├── db/                          # SQLite 数据库与各表 DAO
│   ├── l10n/                        # 中英文多语言文案与代理
│   ├── models/                      # 账单、分类、预算、筛选与备份模型
│   ├── providers/                   # 业务状态管理
│   ├── screens/
│   │   ├── root_shell.dart          # 悬浮胶囊底栏与主框架
│   │   ├── detail/                  # 明细、记一笔、搜索与快捷筛选
│   │   ├── stats/                   # 统计图表与预算执行
│   │   ├── profile/                 # 我的主页
│   │   ├── manage/                  # 分类管理与预算管理
│   │   ├── data/                    # 数据导入导出与预览
│   │   └── settings/                # 应用设置与关于页面
│   ├── services/                    # 导入导出服务
│   ├── theme/                       # Material 3 主题与色彩体系
│   ├── utils/                       # 金额格式化、日期、计算器与备份编解码
│   └── widgets/                     # 悬浮顶栏、平铺日期选择器、分类网格等通用组件
├── test/                            # 单元测试与冒烟测试
├── tool/
│   ├── build_release.ps1            # Windows 分 ABI 混淆发布构建脚本
│   └── build_release.sh             # Linux/macOS 分 ABI 混淆发布构建脚本
├── CHANGELOG.md                     # 版本更新日志
└── pubspec.yaml                     # Flutter 依赖与版本配置
```

### 构建与安装

#### 1. 克隆与运行

```bash
git clone https://github.com/zhijianyang123/account_book-Refactored-Version.git
cd account_book-Refactored-Version
flutter pub get
flutter test
flutter run
```

#### 2. 构建精简正式包（分 ABI + 混淆）

```powershell
# Windows
powershell -ExecutionPolicy Bypass -File tool/build_release.ps1
```

```bash
# Linux / macOS
bash tool/build_release.sh
```

> 正式签名密钥 `android/key.properties` 与 `android/app/*.jks` 已加入 `.gitignore`，不会提交到仓库。

---

## 隐私与安全

- 所有账目数据仅保存在本地设备，不上传云端。
- 仓库严格排除签名密钥（`*.jks`、`*.keystore`、`key.properties`）、本地环境配置（`local.properties`）及个人截图与临时构建产物。
