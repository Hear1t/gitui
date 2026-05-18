# Git UI 🌙

> 一个基于 **Tauri + React + TypeScript** 的赛博朋克风格 Git 可视化桌面应用。

![Lucy](public/lucy.jpg)

帮助你直观理解仓库的提交历史、分支结构、未提交更改，以及代码语言占比。界面设计灵感来自赛博朋克边缘行者（Cyberpunk Edgerunners）的终端面板风格。

## ✨ 功能

| 模块 | 功能描述 |
|------|---------|
| 📊 **仪表盘** | 当前分支、已暂存/未暂存/未跟踪文件数量、分支列表、**代码语言占比** |
| 📜 **提交历史** | 时间线展示最近 50 条提交，点击可查看每次提交改了哪些文件，**Merge 提交用青色标识** |
| 📝 **未提交更改** | 分开展示 staged / unstaged 文件，**点击文件可直接展开 diff 预览** |
| 🔍 **差异对比** | 查看未暂存、已暂存或任意一次提交的完整 diff，带行号双栏显示 |
| 🔍 **自动扫描** | 一键扫描本地 Git 仓库，无需手动输入路径 |
| 🔄 **分支切换** | 点击分支列表中的任意分支即可 checkout 切换 |
| ⬇️ **检查更新** | 接入 Tauri Updater，可自动检查并安装新版本 |

## 🎨 界面风格

- **主题**：赛博朋克暗色主题（Cyberpunk Dark）
- **主色调**：荧光绿 `#00ff88`、琥珀黄 `#f5e642`、电青 `#00d4ff`
- **字体**：Rajdhani（标题）+ JetBrains Mono（代码）
- **特效**：扫描线动画、发光边框、脉冲状态点

## 🛠️ 技术栈

| 层级 | 技术 |
|------|------|
| 桌面框架 | Tauri v2 (Rust) |
| 前端 | React 19 + TypeScript |
| 样式 | Tailwind CSS v3 |
| 构建 | Vite |
| 字体 | Rajdhani + JetBrains Mono |

## 📦 安装

### 开发模式

```bash
# 克隆仓库
git clone https://github.com/YOUR_USERNAME/gitui.git
cd gitui

# 安装依赖
npm install

# 启动开发模式（热更新）
npm run tauri dev
```

### 构建生产版本

```bash
# 构建 macOS 应用
npm run tauri build

# 产物在 src-tauri/target/release/bundle/macos/gitui.app
```

## 🚀 发布到 GitHub Releases（自动更新）

1. 在 GitHub 创建私有仓库
2. 设置 `TAURI_SIGNING_PRIVATE_KEY` 和 `TAURI_SIGNING_PRIVATE_KEY_PASSWORD` 环境变量
3. 推送 tag 触发 GitHub Actions 自动构建
4. 应用会自动从 GitHub Releases 检查并下载更新

```bash
# 设置签名密钥
export TAURI_SIGNING_PRIVATE_KEY="你的私钥"
export TAURI_SIGNING_PRIVATE_KEY_PASSWORD="你的密码"

# 构建并签名
npm run tauri build
```

## 📁 项目结构

```
gitui/
├── src/
│   ├── main.tsx              # React 入口
│   ├── App.tsx               # 主布局
│   ├── App.css               # 全局样式（赛博朋克主题）
│   ├── types.ts              # TypeScript 类型定义
│   ├── hooks/
│   │   └── useGit.ts         # Git 数据获取 Hook
│   ├── components/
│   │   ├── Sidebar.tsx       # 侧边栏（Lucy 头像 + 导航）
│   │   ├── RepoPathInput.tsx # 路径输入 + 扫描 + 检查更新
│   │   └── DiffContent.tsx   # 共享 diff 渲染组件
│   └── pages/
│       ├── Dashboard.tsx     # 仪表盘（统计 + 语言占比 + 分支）
│       ├── History.tsx       # 提交历史（时间线）
│       ├── Changes.tsx       # 未提交更改（可展开 diff）
│       └── DiffViewer.tsx    # 差异对比
├── src-tauri/
│   ├── src/lib.rs            # Rust 后端：Git 命令封装
│   ├── tauri.conf.json       # Tauri 配置（含 Updater）
│   └── capabilities/
│       └── default.json      # 权限配置
└── public/
    └── lucy.jpg              # Lucy 侧边栏头像
```

## 🔑 核心命令（Rust 后端）

| 命令 | 功能 |
|------|------|
| `get_repo_info` | 获取当前分支、文件状态统计 |
| `get_status` | 获取 staged / unstaged 文件列表 |
| `get_log` | 获取提交历史 |
| `get_branches` | 获取分支列表 |
| `get_diff` | 获取 diff 文本 |
| `get_file_diff` | 获取单个文件的 diff |
| `get_commit_files` | 获取某次提交更改的文件 |
| `get_languages` | 扫描仓库文件，统计语言占比 |
| `checkout_branch` | 切换分支 |
| `scan_repos` | 扫描本地 Git 仓库 |
| `is_git_repo` | 验证路径是否为 Git 仓库 |

## 📝 License

MIT License © 2026
