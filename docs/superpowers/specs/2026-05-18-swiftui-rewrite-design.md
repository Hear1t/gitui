# Git UI · SwiftUI 重构设计文档

- **Spec 日期**: 2026-05-18
- **目标版本**: v0.2.0
- **分支**: `feat/swiftui-rewrite`
- **状态**: 设计已确认，待实施
- **关联前一版**: v0.1.1（Tauri + React，保留在 `main`）

---

## 1. 概述

将现有的 Tauri + React + Rust 实现完全替换为原生 SwiftUI 应用。目标 macOS Tahoe (26.x) 专属，拥抱 Liquid Glass 设计语言，同时保留现有的赛博朋克视觉调性（霓虹绿 / 琥珀黄 / 电青、Lucy 头像、扫描线动画、发光边框）。

**重构动机**：
- 「符合 Mac 桌面端」的原生质感（vibrancy、SF Pro、原生 sidebar 折叠、Tinted Icon 自适应）只在 SwiftUI 上能做到 100%
- Tauri 在 macOS 上的窗口装饰、字体渲染、动效曲线、自动更新等仍有妥协
- 期望借此机会接入 macOS Tahoe 新特性：Liquid Glass、Icon Composer、`.glassEffect()`、新版 `NavigationSplitView`

## 2. 目标与非目标

### 2.1 In-scope（MVP）
- 三个核心页面：`Dashboard`、`History`、`Changes`（含 inline diff）
- 11 个现有 Git 命令的 1:1 功能等价移植
- Compact 折叠侧边栏（220px ↔ 60px）
- Branch Fork App Icon（Icon Composer 制作，自适应 6 种系统模式）
- Sparkle 2 自动更新
- 现有 React 版本继续保留在 `main` 分支，可独立发布 patch

### 2.2 Out-of-scope（暂不做）
- 写操作（stage / unstage / commit / push / pull）—— 留给后续版本
- 独立的 `DiffViewer` 页面（合并到 `Changes` 的内嵌 diff 面板）
- macOS Tahoe 以下版本兼容
- Windows / Linux 支持
- 重新设计 React 版（main 上的 v0.1.x 维持现状）

## 3. 决策记录

| # | 维度 | 决策 | 备选 |
|---|---|---|---|
| D1 | 技术栈 | SwiftUI 完全重构 | Tauri 内深度优化 / 仅换皮肤 |
| D2 | 最低 OS | macOS Tahoe (26.0+) | Sequoia / Sonoma |
| D3 | 设计语言 | Liquid Glass 骨架 + 赛博朋克强调 | 纯原生 / 纯赛博 |
| D4 | 功能范围 | MVP 三页 | 1:1 全量 / 借机扩写 |
| D5 | Git 数据层 | `Process` 调本机 git CLI | SwiftGit2 / libgit2 |
| D6 | 侧边栏交互 | Compact 模式（220 ↔ 60） | 完全隐藏 / 三档位 |
| D7 | App Icon | A · Branch Fork | B/C/D/E/F |
| D8 | 自动更新 | Sparkle 2.x | 仅检测版本号 / MVP 不做 |
| D9 | 分支策略 | `feat/swiftui-rewrite`，main 保留 React 版 | 直接覆盖 main |
| D10 | 应用名 | 保持 `Git UI` / Bundle `com.gitui.app` | 改名 |

## 4. 项目结构

```
GitUi/                                    # repo 根目录
├── (现有 React/Tauri 文件保留)
├── docs/
│   ├── superpowers/specs/              # 本设计文档所在
│   └── mockups/                         # 侧边栏/图标 mockup HTML
└── swift/                               # SwiftUI 重构子项目
    ├── GitUI.xcodeproj/
    ├── GitUI/
    │   ├── App/
    │   │   ├── GitUIApp.swift           # @main, Scene, NavigationSplitView 装配
    │   │   └── AppState.swift           # @Observable 全局状态
    │   ├── Views/
    │   │   ├── Sidebar/                 # 详见 §6.2
    │   │   ├── Toolbar/                 # RepoPathBar
    │   │   ├── Dashboard/
    │   │   ├── History/
    │   │   ├── Changes/
    │   │   └── Common/                  # Theme, ScanlineOverlay, GlowBorder
    │   ├── Services/
    │   │   ├── GitService.swift         # actor, 11 个 git 命令
    │   │   ├── RepoScanner.swift
    │   │   └── LanguageStats.swift
    │   ├── Models/
    │   │   └── GitModels.swift
    │   └── Resources/
    │       ├── Assets.xcassets/
    │       │   ├── AppIcon.icon         # Icon Composer 输出
    │       │   └── Lucy.imageset/
    │       └── Fonts/
    │           ├── Rajdhani-*.ttf
    │           └── JetBrainsMono-*.ttf
    ├── GitUITests/
    │   ├── GitServiceTests.swift
    │   └── LanguageStatsTests.swift
    └── Package.resolved                 # SPM 依赖：Sparkle
```

**为什么用 `swift/` 子目录而不是新建仓库**：
- 允许 main（React）和 `feat/swiftui-rewrite`（Swift）共享一个 `origin/gh-pages`、共享 Issue/Release，便于交叉发版
- README 的安装入口分两段：「macOS 原生版 (Swift)」/「跨平台 Web 版 (Tauri)」
- 未来 React 版终止维护后，可以一次性删除根目录的 React 资源

## 5. Git 数据层

### 5.1 GitService（actor）

```swift
actor GitService {
    enum GitError: Error { case notARepo, commandFailed(String), invalidUTF8 }

    func repoInfo(at path: String) async throws -> RepoInfo
    func status(at path: String) async throws -> [FileStatus]
    func log(at path: String, limit: Int) async throws -> [Commit]
    func branches(at path: String) async throws -> [Branch]
    func diff(at path: String, target: String, staged: Bool) async throws -> String
    func fileDiff(at path: String, file: String, staged: Bool) async throws -> String
    func commitFiles(at path: String, hash: String) async throws -> [CommitFile]
    func scanRepos(root: String, maxDepth: Int) async throws -> [ScannedRepo]
    func languages(at path: String) async throws -> [Language]
    func checkout(at path: String, branch: String) async throws
    func isGitRepo(at path: String) async -> Bool

    private func runGit(_ args: [String], cwd: String) async throws -> String
}
```

### 5.2 移植映射

| Rust 命令 (`src-tauri/src/lib.rs`) | Swift 方法 | 备注 |
|---|---|---|
| `get_repo_info` | `repoInfo(at:)` | `git rev-parse --abbrev-ref HEAD` + `git status --porcelain` 解析 |
| `get_status` | `status(at:)` | porcelain XY 字段解析逻辑 1:1 |
| `get_log` | `log(at:limit:)` | `--format=%H|%h|%an|%ae|%ai|%s|%P` |
| `get_branches` | `branches(at:)` | `git branch -a`，`*` 前缀识别当前分支 |
| `get_diff` | `diff(at:target:staged:)` | |
| `get_file_diff` | `fileDiff(at:file:staged:)` | |
| `get_commit_files` | `commitFiles(at:hash:)` | `git show --name-status --format=` |
| `scan_repos` | `scanRepos(root:maxDepth:)` | `FileManager` 递归，跳过列表沿用 Rust 版 |
| `get_languages` | `languages(at:)` | 扩展名映射 + 字节累加，颜色表沿用 |
| `checkout_branch` | `checkout(at:branch:)` | |
| `is_git_repo` | `isGitRepo(at:)` | `git rev-parse --git-dir` |

### 5.3 Process 包装

```swift
private func runGit(_ args: [String], cwd: String) async throws -> String {
    let task = Process()
    task.executableURL = URL(fileURLWithPath: "/usr/bin/env")
    task.arguments = ["git"] + args
    task.currentDirectoryURL = URL(fileURLWithPath: cwd)

    let stdout = Pipe()
    let stderr = Pipe()
    task.standardOutput = stdout
    task.standardError = stderr

    try task.run()
    task.waitUntilExit()

    let data = stdout.fileHandleForReading.readDataToEndOfFile()
    guard let output = String(data: data, encoding: .utf8) else {
        throw GitError.invalidUTF8
    }

    if task.terminationStatus != 0 {
        let err = String(data: stderr.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        throw GitError.commandFailed(err)
    }
    return output
}
```

**取舍**：
- 用 `/usr/bin/env git` 而非硬编码 `/usr/bin/git`，避免用户用 Homebrew git 时的路径偏差
- 单次同步 `waitUntilExit()` 简单可控；后续如果遇到大仓库 `log` 阻塞 UI，再切到异步 stream 解析

## 6. UI 架构

### 6.1 顶层布局：`NavigationSplitView`

```swift
NavigationSplitView(columnVisibility: $appState.sidebarVisibility) {
    SidebarView()
        .navigationSplitViewColumnWidth(
            min: 60, ideal: appState.sidebarCollapsed ? 60 : 220, max: 240
        )
        .glassEffect()  // macOS 26 自动磨砂玻璃
} detail: {
    VStack(spacing: 0) {
        RepoPathBar()
        currentPageView
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    .background(Color.bgVoid)
    .overlay(ScanlineOverlay())
}
.tint(Color.cyberGreen)
.frame(minWidth: 1000, minHeight: 700)
```

### 6.2 Sidebar 折叠机制

- 默认 220px，宽度由 `AppState.sidebarCollapsed` 控制
- 折叠时：Lucy 头像区收为顶部 32px 圆头像；导航按钮变为仅图标（48×48 居中）；底部 CONNECTED 徽章隐藏
- 状态持久化：`@AppStorage("sidebarCollapsed") var sidebarCollapsed: Bool = false`
- 快捷键：`⌘\`（自定义 menu command），同时保留 `⌘⌥S` 系统标准
- 切换动画：`.animation(.smooth(duration: 0.32), value: sidebarCollapsed)`

```swift
struct SidebarView: View {
    @Environment(AppState.self) private var app
    var body: some View {
        VStack(spacing: 0) {
            if app.sidebarCollapsed {
                LucyAvatarMini()    // 32×32 圆头像
            } else {
                LucyHeader()        // 132px Lucy 大头像 + LUCY 标题
            }
            NavSection()            // 三个按钮 Dashboard/History/Changes
            Spacer()
            if !app.sidebarCollapsed { ConnectedBadge() }
        }
    }
}
```

### 6.3 视觉系统：Liquid Glass + 赛博朋克融合

颜色常量定义（`Views/Common/Theme.swift`）：

```swift
extension Color {
    static let bgVoid     = Color(red: 0.008, green: 0.016, blue: 0.039)   // #02040a
    static let bgPanel    = Color(red: 0.039, green: 0.055, blue: 0.094)   // #0a0e18
    static let bgCard     = Color(red: 0.059, green: 0.078, blue: 0.125)   // #0f1420
    static let cyberGreen = Color(red: 0.000, green: 1.000, blue: 0.533)   // #00ff88
    static let cyberCyan  = Color(red: 0.000, green: 0.831, blue: 1.000)   // #00d4ff
    static let cyberYellow = Color(red: 0.961, green: 0.902, blue: 0.259)  // #f5e642
    static let textPrimary = Color(red: 0.910, green: 0.929, blue: 0.961)  // #e8edf5
    static let textDim     = Color(red: 0.353, green: 0.392, blue: 0.471)  // #5a6478
}
```

| 元素 | 实现 |
|---|---|
| 窗口背景 | `Color.bgVoid`（深 Void 黑） |
| Sidebar 材质 | `NavigationSplitView` 自带 Liquid Glass + 我们再叠 `.background(Color.bgPanel.opacity(0.85))` 增加暗度 |
| Toolbar | 默认 glass strip，`.background(.thinMaterial)` |
| 主内容卡片 | `RoundedRectangle(cornerRadius: 12).fill(Color.bgCard).overlay(GlowBorder())` |
| 强调色 | `tint(Color.cyberGreen)` 注入到 Scene 根部 |
| 扫描线 | `ScanlineOverlay`：基于 `Canvas` 绘制 1px 横纹，180° 渐变，blend mode `.screen`，`allowsHitTesting(false)` |
| 发光边框 | `.glow(color: .cyberGreen, radius: 8, opacity: 0.4)` ViewModifier |
| 状态点 | `.symbolEffect(.pulse)`（SF Symbol 内置脉冲） |
| 字体 | 标题 `Font.custom("Rajdhani-Bold", size: 18)`，代码 `Font.custom("JetBrainsMono-Regular", size: 12)`，正文 `Font.system()` |

### 6.4 三个页面

| 页面 | 主要组件 | 数据来源 |
|---|---|---|
| Dashboard | `StatCard` × 3（commits/branches/unstaged）、`LanguageBar`（横向占比条）、`BranchList`（点击切换） | `repoInfo`, `branches`, `languages` |
| History | `CommitRow` 列表（时间线，Merge commit 青色徽章），点击展开 `CommitDetailSheet` 显示 `commitFiles` | `log`, `commitFiles` |
| Changes | `FileRow` 列表（staged/unstaged 分组），点击展开 `FileDiffPanel`（行号双栏） | `status`, `fileDiff` |

## 7. App Icon · Branch Fork

### 7.1 造型规范

- 100×100 viewBox 中：
  - 主节点（绿）`#00ff88` at (25, 25)，半径 9
  - 中点（绿）at (25, 75)，半径 9
  - 分支节点（青）`#00d4ff` at (75, 70)，半径 9
  - 主线：`(25,25)` → `(25,75)` 直线，6px stroke，linecap round
  - 分支线：`(25,50)` 起点经 `(45,70)` 拐到 `(75,70)`，6px stroke，linecap round
- 圆角矩形容器：macOS 26 squircle，由 Icon Composer 自动生成

### 7.2 Icon Composer 工作流

1. 用 Sketch / Figma / Affinity Designer 绘制 1024×1024 三层 PNG：
   - **Background**: 径向渐变 `#0a1018 → #02040a`（中心高光）
   - **Foreground - Lines**: 主线（绿）+ 分支线（青），6px stroke，无填充
   - **Foreground - Nodes**: 三个圆点（绿绿青）
2. 打开 Xcode 26 → File → New → Icon Composer
3. 拖入三层 → 设置每层的 Specular / Glass / Translucent 属性
4. 导出 `.icon` → 放入 `Assets.xcassets/AppIcon.icon`
5. Xcode 自动派生 6 种系统模式（Default / Dark / Mono / Tinted / Clear Light / Clear Dark）

### 7.3 输出验证清单

| 模式 | 期望视觉 |
|---|---|
| Default | 深色渐变背景 + 彩色霓虹线条 + 玻璃光泽 |
| Dark | 同 Default，但背景更暗 |
| Mono | 单色（白）线条 + 透明背景 |
| Tinted | 系统强调色填充所有线条 |
| Clear Light | 透明背景（在 Light 桌面壁纸上呈现） |
| Clear Dark | 透明背景（在 Dark 桌面壁纸上呈现） |

## 8. 自动更新（Sparkle 2）

### 8.1 集成

- SPM 依赖：`https://github.com/sparkle-project/Sparkle`，version `2.6.0+`
- 在 `Info.plist`:
  - `SUFeedURL` = `https://hear1t.github.io/gitui/appcast.xml`
  - `SUPublicEDKey` = 我们生成的 Ed25519 公钥（base64）
  - `SUEnableInstallerLauncherService` = `true`
- 菜单栏「Git UI → 检查更新…」调用 `SPUStandardUpdaterController.checkForUpdates(_:)`

### 8.2 Appcast 托管

- 复用现有 `origin/gh-pages` 分支
- 路径：`/appcast.xml`，每次发版由 CI 用 `generate_appcast` 工具自动追加 `<item>`
- DMG 通过 `sign_update` 签名，签名嵌入 `<sparkle:edSignature>`

### 8.3 与现有 Tauri Updater 的关系

- 互不干扰：Tauri 版用 Gist `latest.json`，Swift 版用 gh-pages `appcast.xml`
- Tauri 版的 ed25519 pubkey 跟 Sparkle 的不复用（不同算法不同流程）；我们新生成一对 Sparkle 专用密钥

## 9. CI/CD

### 9.1 替换 `.github/workflows/build.yml`

新增独立的 `.github/workflows/build-swift.yml`，触发条件 `tag: v*-swift`：

```yaml
on:
  push:
    tags:
      - 'v*-swift'

jobs:
  build:
    runs-on: macos-latest  # 跟随 GitHub Actions 最新 macOS image（Tahoe 26 已发布大半年，预期 2026 内升级到 macos-26）
    steps:
      - uses: actions/checkout@v4
      - name: Select Xcode
        run: sudo xcode-select -s /Applications/Xcode_26.app   # 跟随 macOS Tahoe 命名规则，Xcode 26 是 Apple 2025 秋发布的版本
      - name: Build
        working-directory: swift
        run: xcodebuild -project GitUI.xcodeproj -scheme GitUI -archivePath build/GitUI.xcarchive archive
      - name: Export
        working-directory: swift
        run: xcodebuild -exportArchive -archivePath build/GitUI.xcarchive -exportPath build/export -exportOptionsPlist ExportOptions.plist
      - name: Create DMG
        run: |
          brew install create-dmg
          create-dmg --window-size 540 380 --icon-size 100 swift/build/export/GitUI.app
      - name: Generate Appcast
        env:
          SPARKLE_PRIVATE_KEY: ${{ secrets.SPARKLE_PRIVATE_KEY }}
        run: |
          # Sparkle 提供的 generate_appcast 命令
          generate_appcast --download-url-prefix "https://github.com/Hear1t/gitui/releases/download/${{ github.ref_name }}/" build/
      - name: Publish to gh-pages
        run: |
          # 把 build/appcast.xml + DMG 推上去
          ...
      - name: GitHub Release
        uses: softprops/action-gh-release@v2
        with:
          files: build/*.dmg
```

### 9.2 Tauri workflow 保留

`.github/workflows/build.yml` 继续监听 `v*`（无 `-swift` 后缀）触发 Tauri 构建。两套互不影响。

## 10. 实施分阶段

| Phase | 任务 | 产出 | 大致时长 |
|---|---|---|---|
| 0 | Xcode 项目骨架 + SPM 依赖 + 字体导入 + Theme.swift | 能编译运行的空壳 | 0.5d |
| 1 | GitService 11 个命令移植 + 单测 | 全部测试绿 | 1d |
| 2 | 主壳：NavigationSplitView + Sidebar (Compact) + RepoPathBar | 能切页面但无数据 | 0.5d |
| 3 | 三页内容接 GitService | 跟当前 v0.1.1 功能等价 | 1d |
| 4 | Visual polish：扫描线 / 霓虹 / Liquid Glass 调优 | 视觉验收 | 0.5d |
| 5 | App Icon：Icon Composer 制作 + Assets 入库 | 6 种模式截图验收 | 0.5d |
| 6 | Sparkle 集成 + GitHub Actions Swift workflow | CI 跑通 | 0.5d |
| 7 | 发布 `v0.2.0-swift` 首版 | Release 页面 + DMG + appcast | 0.5d |

**总预估**: 5 个工作日

## 11. 风险与缓解

| 风险 | 概率 | 缓解 |
|---|---|---|
| Liquid Glass API 不稳定 | 低 | macOS 26 已正式发布，API 已稳定；用 `#available` 兜底 |
| Icon Composer 输出在低分辨率下糊 | 中 | 在 64/128/256/512/1024 各分辨率人工验收 |
| 大仓库 `git log` 阻塞 UI | 中 | GitService 用 `actor` 隔离，所有调用 `async`；UI 显 spinner |
| Process 找不到 git | 低 | 我们不走 Mac App Store，App Sandbox 关闭；但仍用 `/usr/bin/env git` 兼容用户的 Homebrew/Xcode CLT 路径；启动时 `which git` 失败则在 UI 显「未检测到 git，请先安装 Xcode Command Line Tools」 |
| Sparkle Ed25519 密钥泄漏 | 低 | 私钥进 GitHub Secret，本地保存 1Password |
| gh-pages 缓存导致 appcast 更新延迟 | 中 | CDN cache 默认 10min，可接受；发版前可强制 purge |
| Rajdhani 字体许可 | 低 | Rajdhani 是 OFL 1.1，可商用可重分发 |

## 12. 未决问题

无（截至 2026-05-18 brainstorming session 结束所有问题均已落定）。

## 13. 后续工作（v0.3+ 不在本 spec 范围）

- 写操作：stage / unstage / commit message / push / pull
- 单独的 `Diff Viewer` 全屏页面
- Repo bookmarks（最近打开仓库列表）
- 支持 multiple 仓库 tab
- Touch Bar 支持（如果用户机有）
- Keyboard navigation 完整覆盖
