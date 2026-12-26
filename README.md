# Hoardy iOS

把 macOS 上的收藏工具 **Hoardy 0.24.0 (173)** 用原生 SwiftUI 重写成 iOS 应用：收藏链接、按合集/标签/作者整理、隐私空间、创作空间（Studio）写四平台草稿，全量数据在本机持久化，可导出/导入备份。CI 用 `CODE_SIGNING_ALLOWED=NO` 构建未签名 IPA，TrollStore 可直接安装。

[![Build IPA](https://github.com/a126800/hoardy-ios/actions/workflows/build-ipa.yml/badge.svg)](https://github.com/a126800/hoardy-ios/actions/workflows/build-ipa.yml)

- Bundle ID：`io.github.a126800.hoardy`
- 版本：`1.0.1 (2)`
- 目标：iOS 15.0+，arm64，iPhone
- 许可：MIT（仅覆盖本仓库新写的代码；不含原应用任何二进制或图标资源）

## 截图

| 收藏库 | 添加链接 |
| --- | --- |
| ![library](https://github.com/a126800/hoardy-ios/releases/latest/download/library.png) | ![app](https://github.com/a126800/hoardy-ios/releases/latest/download/app.png) |

截图由 CI 在 iPhone 模拟器上真实运行应用后用 `xcrun simctl io screenshot` 抓取，同时作为 Release 附件提供。

## 功能

**收藏库**

- 输入或粘贴 URL 收藏，自动抓取 `og:` / `twitter:` 元信息（标题、摘要、作者、站点、封面），可选把封面存到本机
- 规范化去重（去 `www`、跟踪参数、尾斜杠），可用设置关闭
- 收藏页支持：搜索（标题/摘要/笔记/作者/站点/URL/标签）、按合集 / 标签 / 作者筛选、星标、归档、三种排序
- 详情页：打开原文（Safari）、分享、复制链接、笔记、标签增删、改合集、加入创作空间、删除（可撤销）
- 隐私空间：Face ID / 触控 ID / 设备密码解锁；隐私收藏不出现在搜索、导出与分享里

**创作空间 Studio**

- 创作项目、参考帖（从收藏挑，移除不影响原收藏）、思路与拆解文本
- 四个平台草稿：X、Instagram、Facebook 广告、WhatsApp 广告
- 发布前检查按原版文案的规则逐条校验：X 280（Premium 4000）/≤4 图；IG 2200/≤30 hashtag/1–10 图；FB 主文案 125 折叠提示、标题与描述 255、≥1 图、≤10；WhatsApp 描述严格 ≤90、≥1 图、≤10
- 配图位：每槽位多版本（照片图库导入），可勾选进入草稿，支持一键复制文案与导出素材

**数据**

- 全量库 JSON 原子写入 `Application Support/Hoardy/library.json`，启动即恢复
- 导出全部收藏 / 单条收藏（UTI `com.johnsion.seedbox.post`，扩展名 `.hoardy`）、从备份文件导入（自动跳过重复与隐私收藏）
- 设置持久化：外观、语言、去重开关、封面下载、排序、隐私空间

**界面**

- iOS 原生 TabView 布局（收藏 / 合集 / 创作空间 / 设置），不是 macOS 窗口的等比缩放
- 深色模式、空态/加载态/错误态、无障碍 identifier、中英双语文案（设置内切换）

## 与原版的功能对照（摘要）

完整逐项表（含证据、验证方式、状态）见 [docs/parity.md](docs/parity.md)，静态分析记录见 [docs/analysis.md](docs/analysis.md)。

- **已实现并验证**（23 项）：添加/去重/元信息抓取/封面、详情与笔记/标签/合集/搜索/排序/星标/归档、隐私空间、删除撤销、Studio 项目/参考帖/四平台草稿校验/配图位、单条与整库导出导入、持久化与设置持久化
- **等价重做**（10 项）：剪贴板收藏入口、空/错态、深色模式、应用图标（原创图形）、启动屏、本地化机制、无障碍、文案复制与素材导出、存储引擎（JSON 取代 SwiftData）、拖拽导入
- **外部依赖受限**（9 项）：Codex 拆解、OpenAI 兼容生图、FB/WhatsApp 广告提交、知识库复核、iCloud 同步（无签名分发无 CloudKit entitlement）、翻译框架（iOS 17.4+）、订阅内购、反馈邮件
- **macOS 专属不可移植**（10 项）：菜单栏图标与全局快捷键、开机启动、Finder/AppleScript/Quick Look、Sparkle 自动更新、本机 `hoardy` CLI 与 Unix socket、Muse 文件桥接、Chrome 远程调试发布、Telegram Bot 发布、多窗口

## 安装（TrollStore）

1. 从 [Releases](https://github.com/a126800/hoardy-ios/releases) 下载 `hoardy-1.0.1-unsigned.ipa`。
2. 把 IPA 传到设备（AirDrop / 文件 App / 局域网传输均可）。
3. 用 TrollStore 打开该 IPA（文件 App 里长按 → 共享 → TrollStore），或在 TrollStore 里点右上角 `+` 选择文件。
4. 点 **Install**，TrollStore 会自动完成签名与安装。
5. 首次进入隐私空间会用设备密码/Face ID 解锁；没有设置密码的设备不会显示隐私空间入口。

IPA 内不含 `embedded.mobileprovision` 与 `_CodeSignature`，这是有意为之：TrollStore 自行签名。

### 产物校验（v1.0.1 实测）

| 项 | 值 |
| --- | --- |
| 下载 | <https://github.com/a126800/hoardy-ios/releases/latest/download/hoardy-1.0.1-unsigned.ipa> |
| 大小 | 612,914 字节 |
| SHA-256 | `3edf3ae3a56991d36b1527594eec5c46d4c969b7c67a0b866a704de0d6927cb7` |
| Bundle ID / 版本 | `io.github.a126800.hoardy` / 1.0.1 (2) |
| 架构 / 平台 | arm64 / `LC_BUILD_VERSION platform=2`（iOS），MinimumOSVersion 15.0 |
| 签名状态 | 无 `_CodeSignature`、无 provisioning（TrollStore 重签） |

仓库内的校验脚本可复现上述结论：

```bash
curl -L -o hoardy.ipa https://github.com/a126800/hoardy-ios/releases/latest/download/hoardy-1.0.1-unsigned.ipa
python3 tools/verify_ipa.py hoardy.ipa
```

## 本地构建

需要 macOS + Xcode 15 或更新（CI 用 `macos-latest` 上最新可用 Xcode）。

```bash
# 单元测试 + UI 测试（模拟器机型自选）
xcodebuild test \
  -project HoardyIOS.xcodeproj \
  -scheme HoardyIOS \
  -destination "platform=iOS Simulator,name=iPhone 15,OS=latest"

# 未签名真机包
xcodebuild build \
  -project HoardyIOS.xcodeproj \
  -scheme HoardyIOS \
  -configuration Release \
  -sdk iphoneos \
  -destination "generic/platform=iOS" \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" DEVELOPMENT_TEAM=""

# 打包成 Payload/ 结构的 IPA
mkdir -p dist/Payload
cp -R build/Build/Products/Release-iphoneos/HoardyIOS.app dist/Payload/
(cd dist && zip -qryX hoardy-1.0.1-unsigned.ipa Payload)
```

工程文件由 `tools/generate_xcodeproj.py` 从源码目录生成（已入库，干净 runner 直接可构建）；改文件名后重新运行它即可：

```bash
python3 tools/generate_xcodeproj.py   # 重新生成 HoardyIOS.xcodeproj 与共享 Scheme
python3 tools/validate_project.py     # pbxproj / scheme / Info.plist 结构自检
python3 tools/make_icons.py           # 重新生成 AppIcon（需要 Pillow）
```

## CI

`.github/workflows/build-ipa.yml`，触发条件 `push` / `pull_request` / `workflow_dispatch` / `v*` tag：

1. 打印 `xcodebuild -version`，用 Python 从 `simctl list` 里挑一个实际可用的 iPhone 模拟器（不写死机型）
2. `xcodebuild test` 跑 XCTest + XCUITest
3. `xcodebuild build` 以 `CODE_SIGNING_ALLOWED=NO` 出未签名 .app
4. 打包 `Payload/` + zip，`unzip` 校验根目录、`Info.plist`、可执行文件、`lipo -info`、`vtool -show-build`
5. 上传 IPA 与测试结果 artifact；打 `v*` tag 时创建 Release 并附 IPA

## 已知限制

- 没有 macOS 主机，原版应用未实际运行过；规格来自静态分析（二进制符号、Info.plist、833 条本地化字符串、内置 CLI 文档），因此原版的确切布局、动效、菜单顺序**未**逐一比对，iOS 版按 iOS 交互规范重做布局。
- 未在真机安装验证；行为验证在模拟器完成，安装包只做了结构与 Mach-O 校验。
- iCloud 双向同步、Codex/生图/Chrome/Telegram 发布、订阅内购、翻译框架均未实现，原因逐项写在 [docs/parity.md](docs/parity.md)。
- 未做 Share Extension（未签名分发下扩展不可用），添加收藏走 App 内输入/剪贴板。
- 隐私空间的加密只依赖 iOS 数据保护，未额外做数据库级加密；原版同样依赖系统锁。

## 目录

```
HoardyIOS/            应用源码（SwiftUI，iOS 15+）
HoardyIOSTests/       XCTest 单元/集成测试
HoardyIOSUITests/     XCUITest 主流程测试
HoardyIOS.xcodeproj/  由 tools/generate_xcodeproj.py 生成
docs/analysis.md      原应用静态分析（规格证据）
docs/parity.md        逐项功能验收表
tools/                工程生成、图标生成、结构自检脚本
```
