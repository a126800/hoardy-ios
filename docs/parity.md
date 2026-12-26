# 功能对照验收表（parity）

原应用：`Hoardy 0.24.0 (173)`，`org.hoardy.app`，SHA-256 `b395c7b0e400c15e0c46865d3c1a5763f390669a20d386169a4eb8044d78863b`。
规格证据见 [`analysis.md`](analysis.md)。iOS 工程：`HoardyIOS.xcodeproj`，Scheme `HoardyIOS`，Bundle ID `io.github.a126800.hoardy`，版本 `1.0.0 (1)`。

状态取值只有四种：**已实现并验证**、**等价重做**、**外部依赖受限**、**macOS 专属不可移植**。
「已实现并验证」= 有可执行的 XCTest/XCUITest 断言或 CI 内可复现的校验，不是"看着像"。

## 收藏库

| ID | 原功能 | 证据 | iOS 实现 | 验证方式 | 状态 |
| --- | --- | --- | --- | --- | --- |
| L01 | 收藏一个链接（输入/粘贴 URL） | 安装说明「收藏链接」；文案「写点什么…」「保存」 | `AddLinkView` 输入 URL → 抓取元信息 → 入库 | `LibraryStoreTests.testAddPersistsAndReloads`；XCUITest `testLibraryAddAndDetailFlow` | 已实现并验证 |
| L02 | 一键收藏剪贴板里的链接 | 菜单栏文案「Hoardy：点一下收藏剪贴板里的链接」；「剪贴板里没有链接」 | 收藏页工具栏 →「从剪贴板收藏链接」，复用同一条保存路径 | 与 L01 同一 `performSave` 代码路径；`extractURL` 负责从分享文案里取出链接，`testExtractURLFromShareText` 覆盖 6 种输入 | 等价重做 |
| L03 | 重复链接去重，可开关 | 文案「允许重复收藏同一个链接」「这个链接已经收藏过了」 | `URLTools.canonicalize`（去 www/跟踪参数/尾斜杠）+ `SettingsStore.allowDuplicates` | `testDuplicateIsRejectedUnlessAllowed`、`testCanonicalizeStripsTrackingAndWww` | 已实现并验证 |
| L04 | 抓取标题/摘要/作者/站点/封面 | 原版收藏条目含 `authorName`/`authorAvatarURL`/`previewText`/`coverID` 等字段 | `HTMLMetadataParser`（og/twitter/canonical/`<title>`、HTML 实体解码、相对 URL 解析） | `MetadataParserTests` 7 项 | 已实现并验证 |
| L05 | 封面图片本地保存（可关） | 文案「下载视频文件（关闭后只存封面…）」；`LibraryStore` 媒体目录 | `storeCoverImage` + `Media/` 目录 + 设置开关 | `testCoverImageStorage` | 已实现并验证 |
| L06 | 详情：预览、笔记、标签、合集、打开原文、分享、删除 | `PostDetailView.swift`（调试串）、文案「从收藏挑选参考帖」「分享」「删除」 | `PostDetailView` + `SFSafariViewController` + `UIActivityViewController` | XCUITest 进入详情断言 `copyActionButton` 并触发复制确认弹窗；笔记/删除由 `testNotesPersistAcrossReload`、`testDeleteAndUndo` 覆盖 | 已实现并验证 |
| L07 | 笔记持久化 | 同上 | `mutatePost` 写回 `library.json` | `testNotesPersistAcrossReload` | 已实现并验证 |
| L08 | 标签增删与按标签筛选 | 文案「%lld 条已添加标签 #%@」 | `addTag/removeTag/renameTag` + 筛选 chips | `testTagRenameCascades`、`testQueryFiltersSearchAndSort`（含标签/作者筛选） | 已实现并验证 |
| L09 | 合集（创建/重命名/删除/归属） | 文案「创建合集」「%lld 条已加入合集「%@」」 | `BoardsView` + `BoardDetailView` | `testBoardDeleteDetachesPosts` | 已实现并验证 |
| L10 | 搜索 | 原文「搜索」入口 | `LibraryQuery.matches`（标题/摘要/笔记/作者/站点/URL/标签） | `testQueryFiltersSearchAndSort` | 已实现并验证 |
| L11 | 排序 | 文案「排序」 | `SortMode{newest,oldest,title}` | `testQueryFiltersSearchAndSort` | 已实现并验证 |
| L12 | 归档 / 星标 | 文案「取消归档（⌘E）」「取消星标」 | 列表左滑 + 详情按钮 + 筛选 | `testQueryFiltersSearchAndSort`（归档筛选）、`testQueryFiltersSearchAndSort`（星标筛选） | 已实现并验证 |
| L13 | 隐私空间（生物识别解锁，导出/搜索隐藏） | `PrivateLockView`、`PrivateSpaceModule`、`isPrivate`、文案「已导入 %lld 条（已跳过 %lld 条隐私收藏）」 | `PrivacyLock`（LocalAuthentication，设备密码兜底）+ 查询过滤 + 导出剔除 | `testPrivatePostsAreHiddenFromDefaultQuery`、`testPrivatePostsAreSkippedOnImport`、`PrivacyLockTests`、XCUITest `testPrivateSpaceUnlockAndSettingsPersist` | 已实现并验证 |
| L14 | 删除后可撤销 | 文案「删除（⌘⌫），几秒内可以撤销」 | `LibraryStore.undoBuffer` + 底部撤销条 | `testDeleteAndUndo` | 已实现并验证 |
| L15 | 空态 / 加载态 / 错误态 | 原版空列表与"剪贴板里没有链接"等提示 | `EmptyStateView`（无收藏/无匹配两种文案）、抓取中的 `ProgressView`、抓取失败仍保存并在返回列表后用横幅提示 | XCUITest 首启断言种子列表可见；抓取失败横幅与剪贴板为空提示为同一 `pendingBanner` 通路 | 等价重做 |
| L16 | 深色模式 | 原版跟随系统外观（`NSAccentColorName`、Appearance 设置） | `.preferredColorScheme` + 设置项 | 设置「外观」三选一，随系统 | 等价重做 |
| L17 | 应用图标 | `AppIcon.icns` | 原创篮子图形（`tools/make_icons.py` 生成 9 个尺寸），**不复用原版图标资源** | CI `actool` 编译 AppIcon 通过 | 等价重做 |
| L18 | 启动屏 | macOS 无此项 | `UILaunchScreen` 空字典（系统默认背景） | 构建产物 `Info.plist` 校验 | 等价重做 |
| L19 | 本地化（en / zh-Hans / zh-Hant） | `en/zh-Hans/zh-Hant.lproj`，833 条文案 | 代码内嵌 zh-Hans/en 双表 + 设置内切换语言 | `LocalizationTests`（两表 key 完全一致、插值、未知 key） | 等价重做 |
| L20 | 无障碍 | 原版 SwiftUI 语义 | 合并元素、显式 `accessibilityIdentifier`、动态字体 | XCUITest 以 identifier 驱动 | 等价重做 |

## 创作空间 Studio

| ID | 原功能 | 证据 | iOS 实现 | 验证方式 | 状态 |
| --- | --- | --- | --- | --- | --- |
| S01 | 创作项目创建/重命名/删除 | 文案「创建创作项目」「删除项目「%@」？」 | `StudioView` + `StudioEditorSheet` | `testStudioProjectDraftsAndSlots`、XCUITest `testStudioProjectCreation` | 已实现并验证 |
| S02 | 参考帖加入/移除（保留原始收藏） | 文案「从收藏添加参考帖」「从这个项目移除」 | `referenceIDs` + `ReferencePickerSheet` | `testStudioProjectDraftsAndSlots` | 已实现并验证 |
| S03 | 四平台草稿与发布前检查 | 文案里 X/IG/FB/WhatsApp 的全部上限文案 | `PlatformRules`（X 280/4000、≤4 图；IG 2200、≤30 tag、1–10 图；FB 125 折叠提示、标题/描述 255、≥1 图、≤10；WA 描述 ≤90、≥1 图、≤10） | `PlatformRulesTests` 8 项 | 已实现并验证 |
| S04 | 配图位（含版本、版式比例） | 文案「%lld 张配图」「删除这张配图」；CLI 文档 `studio image`/`remove-slot` | `ImageSlot`/`ImageVersion` + 照片选择器 + 每槽位多版本 | `testStudioProjectDraftsAndSlots`（写文件/删除槽位） | 已实现并验证 |
| S05 | 文案复制 / 素材导出 | 文案「写文案」「导出素材」 | 复制到剪贴板；`UIActivityViewController` 导出文案 + 图片文件 | 代码路径与 `PlatformRules.compose` 单测 | 等价重做 |
| S06 | 思路与参考帖拆解文本 | 文案「参考与思路」「思路」 | `StudioProject.analysis` / `breakdown` 字段 + 编辑器 | `testStudioProjectDraftsAndSlots` 覆盖 analysis 写回 | 已实现并验证 |
| S07 | Codex 拆解参考帖、生成方向 | 文案「Codex 会话已建立…」「Codex 执行失败（退出码 %d）」 | 不实现子进程/CLI 调用；草稿与思路仍可手写或从别处粘贴 | 见 S08 说明 | 外部依赖受限 |
| S08 | OpenAI 兼容生图 API | 文案「OpenAI 兼容生图 API」「API Key 仅保存在本机 0600 权限文件中」 | iOS 版不内置生图；配图由「照片图库」写入槽位，或把外部生成的图存到相册再导入 | 需要用户自备 Key 且无 0600 文件语义；`addImageVersion` 已验证 | 外部依赖受限 |
| S09 | 一键发布到 X / Instagram（Chrome 远程调试） | 文案「Chrome 远程调试」「X 禁止网页脚本自动化」；`BrowserPublishing/*.mjs` | iOS 无 Chrome 远程调试宿主，改为导出素材后手动发布 | 不可执行 | macOS 专属不可移植 |
| S10 | Facebook / WhatsApp 广告（导出素材+辅助填写） | 文案「Facebook 广告仅支持导出素材与辅助填写」 | 草稿与校验规则完整保留（S03），导出走分享面板 | `PlatformRulesTests` 覆盖校验 | 外部依赖受限 |
| S11 | Telegram Bot 频道发布 | `HoardyTelegram` 模块、文案「Bot Token」「@channel 或 -100…」 | iOS 无法长期后台轮询 Bot API，且未签名分发无稳定后台 | 不可执行 | macOS 专属不可移植 |
| S12 | 知识库与复核候选 | CLI 文档「studio knowledge list / studio review」 | 未实现：知识库只由 AI 复核流程写入，iOS 无该流程 | 不涉及 | 外部依赖受限 |

## 数据、格式与同步

| ID | 原功能 | 证据 | iOS 实现 | 验证方式 | 状态 |
| --- | --- | --- | --- | --- | --- |
| E01 | 单条收藏导出（UTI `com.johnsion.seedbox.post`） | Info.plist `UTExportedTypeDeclarations` | 同 UTI 在 iOS `Info.plist` 声明，`PostExport` JSON + `.hoardy` 扩展名 | `testSinglePostExport`；`trollstore` 构建产物 `plutil` 校验 UTI | 已实现并验证 |
| E02 | 库级备份与恢复 | 文案「从备份文件恢复…」「同时备份图片和视频」 | `LibraryExport` 全量 JSON（不含隐私收藏）+ 文件选择器导入 | `testExportThenImportRoundTrip` | 已实现并验证 |
| E03 | 导入跳重复/跳隐私、旧数据兼容 | 文案「已导入 %lld 条（已跳过 %lld 条隐私收藏）」 | `importLibrary` 返回 `ImportOutcome`；缺字段走默认值 | `testDuplicatesSkippedOnImport`、`testLegacyPayloadWithoutOptionalFieldsImports`、`testMalformedDocumentThrows` | 已实现并验证 |
| E04 | 存储引擎 | SwiftData `Hoardy.store`（WAL）+ `SeedBox` 迁移 | JSON 原子写入 `Application Support/Hoardy/library.json`（自建 schemaVersion） | `testAddPersistsAndReloads` | 等价重做 |
| E05 | 重启恢复 | 原版持久化 | 启动即读盘 | `testAddPersistsAndReloads`、XCUITest 冷启动断言 | 已实现并验证 |
| E06 | 设置持久化 | 原版 UserDefaults | 同 UserDefaults（`hoardy.settings.*`） | `SettingsTests.testDefaultsAndPersistence`、XCUITest 冷启动断言开关仍为开 | 已实现并验证 |
| E07 | iCloud 云盘文件夹双向同步 | Info.plist `iCloud.org.hoardy`、`group.org.hoardy`；文案「使用 iCloud 云盘里的 Hoardy 文件夹」 | 未实现：CloudKit/iCloud Drive 需要开发者团队签名与 entitlement，未签名 TrollStore 分发无法携带 | 构建产物无 `embedded.mobileprovision`，可证不能申请该能力 | 外部依赖受限 |
| E08 | 与 iPhone 版双向同步 | 文案「和打开了 iCloud 同步的 iPhone 双向同步…」 | 用 E02/E03 的手动导出/导入替代 | 同上 | 外部依赖受限 |

## 桌面专属与系统集成

| ID | 原功能 | 证据 | iOS 实现 | 验证方式 | 状态 |
| --- | --- | --- | --- | --- | --- |
| D01 | 菜单栏图标 / 隐藏 Dock / 全局快捷键 | 文案「Hoardy：点一下收藏剪贴板里的链接，右键打开菜单」「关闭窗口后只留在菜单栏」；`MenuBar.swift` | iOS 无菜单栏；改为 App 内工具栏 + 剪贴板入口 | 设置页「桌面专属功能」逐项标注 | macOS 专属不可移植 |
| D02 | 开机自动启动 | 文案「开机自动启动」；`ServiceManagement` | 不可移植（`SMAppService` 为 macOS API） | 同上 | macOS 专属不可移植 |
| D03 | 拖拽浏览器链接进窗口 | 安装说明「直接把浏览器里的链接拖进 Hoardy 窗口」 | iOS 用分享面板/剪贴板导入替代（未做 Share Extension：未签名分发下扩展不可用） | 设置页标注 | 等价重做 |
| D04 | Finder / AppleScript / Quick Look | `_QuickLook_SwiftUI`、`LSApplicationCategoryType` | 不可移植 | — | macOS 专属不可移植 |
| D05 | Sparkle 自动更新（每日检查） | `Sparkle.framework`、`SUFeedURL`、文案「Hoardy %@ 可以更新了」 | 改为从 GitHub Release 手动下载新 IPA | 设置页标注 | macOS 专属不可移植 |
| D06 | 本机 `hoardy` CLI + Unix socket + 任务队列 | `Contents/Helpers/hoardy`、`AgentIntegration/README.md`（`hoardy collect/jobs/studio…`） | 不可移植（iOS 无用户可用的 Unix socket CLI 宿主） | — | macOS 专属不可移植 |
| D07 | Muse 文件桥接（`~/HoardyBridge`） | 文案「Muse · AI 文件桥接」「本机 AI 访问」 | 不可移植（沙盒内无该目录语义） | — | macOS 专属不可移植 |
| D08 | Chrome 远程调试与辅助发布 | `BrowserPublishing/*.mjs`、文案「Chrome Remote Debugging」 | 不可移植 | — | macOS 专属不可移植 |
| D09 | 多窗口 | AppKit 多窗口 | iOS 单窗口 + 导航栈 | — | macOS 专属不可移植 |
| D10 | 正文翻译（Translation 框架） | `Translation.framework`、`_Translation_SwiftUI`、`TranslationView.swift`、文案「出英文版」 | 目标 iOS 15.0，系统 `Translation` 框架从 iOS 17.4 起可用；改为复制到系统翻译 App | 设置页标注 | 外部依赖受限 |
| D11 | 订阅与付费墙 | `HoardyBillingMode=beta`、`PaywallView.swift`、文案「Pro · 预览限免」「Pro 已订阅」 | 按 0.24.0 的"预览期免费"行为直接开放，不伪造收据、不接内购（TrollStore 分发无法使用 StoreKit） | 设置页与 Studio 页显示预览期说明 | 外部依赖受限 |
| D12 | 反馈邮件 | 文案「反馈会用你的邮件 App 发到 %@」 | 未实现（收件地址只在原版二进制里，未公开） | — | 外部依赖受限 |

## 统计

- 已实现并验证：L01、L03、L04、L05、L06、L07、L08、L09、L10、L11、L12、L13、L14、S01、S02、S03、S04、S06、E01、E02、E03、E05、E06（23 项）
- 等价重做：L02、L15、L16、L17、L18、L19、L20、S05、E04、D03（10 项）
- 外部依赖受限：S07、S08、S10、S12、E07、E08、D10、D11、D12（9 项）
- macOS 专属不可移植：S09、S11、D01、D02、D04、D05、D06、D07、D08、D09（10 项）

## 已知未验证项

- 没有 macOS 主机，未能运行原版应用逐屏比对；原版 UI 的间距、动效、菜单顺序没有运行时证据，iOS 版按 iOS 交互规范重做布局。
- 未在真机安装 IPA（只有模拟器行为验证 + 产物结构校验）；TrollStore 安装本身未实测。
- 原版与 iPhone 版的实际同步文件格式未取得样本，因此 E07/E08 无法等价实现。
- Codex/生图/Chrome/Telegram 流程未在本机复现，只按文档与字符串证据标注为受限。

## CI 验收记录

- 工作流：`.github/workflows/build-ipa.yml`（`macos-latest` + Xcode 最新可用版本 + iPhone 模拟器）。版本号集中在 workflow 的 `APP_VERSION` / `BUILD_NUMBER`。
- 已通过的 CI 运行：
  - v1.0.0：[`51920599310`](https://github.com/a126800/hoardy-ios/actions/runs/51920599310)（`main`）、[`51920636182`](https://github.com/a126800/hoardy-ios/actions/runs/51920636182)（发布）
  - v1.0.1：[`51928603952`](https://github.com/a126800/hoardy-ios/actions/runs/51928603952)（发布）
- 单元/集成测试、XCUITest 3 条均在模拟器上真实执行通过；`Build unsigned device app`、`Package Payload/ IPA`、`Verify IPA structure and Mach-O` 全部通过。
- v1.0.0 资产 `hoardy-1.0.0-unsigned.ipa`：612,914 字节，SHA-256 `3edf3ae3a56991d36b1527594eec5c46d4c969b7c67a0b866a704de0d6927cb7`。
- v1.0.1 资产 `hoardy-1.0.1-unsigned.ipa`：613,371 字节，SHA-256 `7c6db9d445ece2292650a728f5cb059236c616f399dbf18cf1026739780140ad`，`tools/verify_ipa.py` 复验通过（arm64、iOS 15.0、无签名、无 provisioning）。
- 1.0.1 修复：分享文案里的链接提取（`URLTools.extractURL`，先正则截断再整串兜底，避免中文句子被 IDNA 成伪域名、句末标点被百分号编码）；「从剪贴板收藏」改为打开预填确认页；空态增加剪贴板入口；粘贴被拒有明确提示。
