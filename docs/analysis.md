# 原始应用静态分析记录（规格证据）

本文件记录把 `Hoardy-0.24.0-173.dmg` 当作唯一功能规格时的取证结果与证据等级。
分析在 Windows 主机上完成，**没有** macOS 运行环境，因此全部结论来自静态分析（证据等级：静态）。凡是只能通过实际运行才能确认的行为，均在 `docs/parity.md` 中标注为未验证。

## 1. 样本标识

| 项目 | 值 |
| --- | --- |
| 原始文件 | `D:\QQ\Hoardy-0.24.0-173.dmg` |
| 大小 | 12,061,350 字节 |
| SHA-256 | `b395c7b0e400c15e0c46865d3c1a5763f390669a20d386169a4eb8044d78863b` |
| DMG 格式 | UDZO（zlib），内含 HFS+ 卷 `4.disk image`，卷标 `Hoardy 0.24.0` |
| 卷内容 | `Hoardy.app`、`Applications` 符号链接、`安装说明.md` |
| 应用路径 | `Hoardy 0.24.0/Hoardy.app` |

抽取方式：`7z x Hoardy-0.24.0-173.dmg`（7-Zip 26.02，DMG/HFS+ 支持）。抽取结果只保存在仓库之外的私有目录，不入库。

## 2. 二进制与运行时

| 项目 | 值 | 证据 |
| --- | --- | --- |
| 主二进制 | `Contents/MacOS/Hoardy`，44,460,208 字节 | 文件列表 |
| 架构 | fat Mach-O，x86_64 + arm64 | Mach-O fat header |
| 加密 | 无 `LC_ENCRYPTION_INFO`，未加壳 | load commands |
| 平台 | `LC_BUILD_VERSION platform=1 (macOS)`，minos 15.0 | load commands |
| 语言 | Swift（`libswiftCore`/`libswift_Concurrency`、`$s` mangled symbols、`View.task @ Hoardy/*.swift` 调试串） | 符号与字符串 |
| UI 框架 | SwiftUI + AppKit | `LC_LOAD_DYLIB` |
| 持久化 | SwiftData（`Hoardy.store`，由 `SeedBox.store` 迁移；WAL/SHM） | 字符串 + SwiftData 符号 |
| 同步 | CloudKit `CKSyncEngine`；容器 `iCloud.org.hoardy`；App Group `group.org.hoardy` | 字符串与 framework 链接 |
| 更新 | Sparkle 2（`SUFeedURL=https://hoardy.org/appcast.xml`，EdDSA 公钥、签名 feed 强制） | Info.plist + `Sparkle.framework` |
| 辅助 CLI | `Contents/Helpers/hoardy`（976,496→611,504 字节独立可执行） | 文件列表 |
| Bundle ID / 版本 | `org.hoardy.app` / `0.24.0 (173)` | Info.plist |
| 最低系统 | macOS 15.0（`LSMinimumSystemVersion`） | Info.plist |
| 本地化 | `en`、`zh-Hans`、`zh-Hant`（`Localizable.strings` 833 项，`Localizable.stringsdict` 复数） | Resources |
| 文档类型 | 导出 UTI `com.johnsion.seedbox.post`（"Hoardy 收藏"，conforms `public.data`） | Info.plist |
| 链接的框架 | AppKit, SwiftUI, SwiftData, CoreData, CloudKit, CryptoKit, LocalAuthentication, NaturalLanguage, Translation, AVKit/AVFoundation, AuthenticationServices, ServiceManagement, Symbols, CoreTransferable, Network, Security, ImageIO, CoreMedia, sqlite3 | load commands |

### 源码模块（由调试字符串推断）

- `Hoardy`：`HoardyMacApp.swift`、`MenuBar.swift`、`ContentView.swift`、`PostDetailView.swift`、`SettingsView.swift`、`StudioSettingsView.swift`、`StudioView.swift`、`Support.swift`、`TranslationView.swift`
- `HoardyStudio`：创作空间（创作项目 / 参考帖 / 草稿 / 配图位 / 知识库与复核）
- `HoardySubscription`：`SubscriptionManager.swift`、`PaywallView.swift`、`AccountView.swift`
- `HoardyTelegram`：Telegram Bot 发布

### 内置资源

- `Contents/Resources/AgentIntegration/`：`README.md`（CLI + Muse 文件桥接规范）、`SKILL.md`、`MUSE.md`、`MUSE-INSTALL.md`、`schema/{collect,result,draft,brief}.json`、`examples/*.json`
- `Contents/Resources/BrowserPublishing/{start,composer}.mjs`：Chrome 远程调试发布脚本
- 三个 SPM 资源 bundle：`HoardyKit_HoardyKit.bundle`、`HoardyKit_HoardySubscription.bundle`、`HoardyKit_HoardyTelegram.bundle`
- `Assets.car`、`AppIcon.icns`

## 3. 数据与文件格式（静态可证）

- 本地库：`~/Library/Application Support/Hoardy/Hoardy.store`（SwiftData 存储，含 `-wal`/`-shm`），由旧名 `SeedBox.store` 迁移而来；存在 `SeedBox-sync-safety` 迁移标记。
- 创作空间：文案说明「本地数据存放在 Application Support/Hoardy/Studio」。CLI 文档进一步给出目录结构：`refs/`（参考帖副本）、`generated/`（生成配图）、`agent-prompt.md`（项目提示词），配图位含「版本」，`studio clean` 删除未被引用的残留图片。
- AI 集成：`~/Library/Application Support/Hoardy/Automation`、CLI 安装在 `~/.local/bin/hoardy`；文件桥接目录 `~/HoardyBridge/`（`AGENTS.md`、`capabilities.json`、`inbox/`、`results/`、`attachments/`），请求 `{"version":1,"requestId":"…","command":"…","argument":"…"}`，结果 `{"version":1,"ok":true,…}`。
- CLI 请求/响应 schema 已在 `AgentIntegration/schema/*.json` 中给出：`collect` 批量收藏（`items[].{url,board,studio,tags}`，最多 100 条）、`jobs` 状态机（`queued/running/partial/completed/failed`）、`draft`（`text` ≤25000、`hashtags` ≤30）。
- 收藏导出 UTI：`com.johnsion.seedbox.post`，通过 `CoreTransferable.CodableRepresentation`（JSON）导出单条收藏。
- iCloud 同步开关：`iCloudSync`、`studio-sync-state.json`、`lastSyncAt`、同步范围为「新收藏、笔记、标签、合集、归档和删除」，媒体优先从 iCloud 取。

## 4. 用户可见功能（由 833 条本地化字符串 + CLI 文档重建）

1. 收藏：菜单栏一键收藏剪贴板链接、拖拽链接入窗口、允许/禁止重复收藏、自动下载媒体、按作者/合集/标签归类、归档、星标、隐私空间（`isPrivate`、`PrivateLockView`、`PrivateSpaceModule`，导入时「已跳过 %lld 条隐私收藏」）。
2. 浏览：全部收藏 / 归档 / 隐私空间 / 合集 / 作者（按收藏数）/ 标签，搜索，排序，列表与卡片。
3. 详情：原文链接预览、笔记、标签、合集归属、分享、删除（可短暂撤销）。
4. 创作空间 Studio：创作项目、参考帖（含拆解 `analysis`）、思路 brief、四个平台的草稿（X / Instagram / Facebook Ads / WhatsApp Ads）、配图位与版本、素材导出、发布检查。
5. 平台规则（字符串即校验文案）：X 文案上限（普通/Premium 4000）、≤4 图；IG ≤2200 字、≤30 hashtag、1–10 图；FB 主文案 125 字折叠提示、标题/描述 ≤255、≥1 图、轮播 ≤10；WhatsApp 描述严格 ≤90、≥1 图、轮播 ≤10。
6. 发布：Chrome 远程调试自动填充（X/IG）、Facebook/WhatsApp 仅导出与辅助填写、Telegram Bot 频道发布、一键发布与逐项结果。
7. AI 与自动化：Codex CLI 拆解参考帖、OpenAI 兼容生图 API（`/images/generations`、`/images/edits`，Key 存本机 0600 文件）、本机 CLI 与 Muse 文件桥接、技能安装。
8. 设置：外观、语言（重启生效）、菜单栏行为、开机启动、iCloud 同步、媒体下载、AI 集成权限、创作空间设置、反馈与使用指南、检查更新。
9. 订阅：`HoardyBillingMode=beta`；Pro 功能含 Studio、iCloud 同步、AI 与自动化、Chrome 发布，0.24.0 状态为「预览期免费」。
10. 翻译：`Translation`/`_Translation_SwiftUI` 框架 + `TranslationView.swift`，用于正文翻译（"出英文版"）。

## 5. 证据等级说明

- **静态**：上述全部结论。未运行应用，因此没有真实截图、动画时序、菜单项顺序等运行时证据。
- 由于没有 macOS 主机，凡是"运行才可见"的行为（例如菜单项确切文案、拖拽反馈、发布流程的真实网络请求）都不作为验收依据；`parity.md` 中相应行标注为受限或不可移植。
