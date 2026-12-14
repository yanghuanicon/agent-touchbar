# AgentTouchBar

<p align="center">
  <a href="https://github.com/yanghuanicon/agent-touchbar/actions/workflows/ci.yml"><img src="https://github.com/yanghuanicon/agent-touchbar/actions/workflows/ci.yml/badge.svg" alt="Build Status" /></a>
  <a href="https://github.com/yanghuanicon/agent-touchbar/releases/latest"><img src="https://img.shields.io/github/v/release/yanghuanicon/agent-touchbar?color=2ea043" alt="Latest Release" /></a>
  <img src="https://img.shields.io/badge/macOS-13%2B%20(Universal)-000000?logo=apple" alt="macOS 13+ Universal" />
  <a href="LICENSE"><img src="https://img.shields.io/github/license/yanghuanicon/agent-touchbar" alt="MIT License" /></a>
</p>

<p align="center">
  <a href="README.md">English</a> | 简体中文
</p>

专为带物理 **Touch Bar（触控栏）** 的 MacBook Pro 打造的原生 Swift 轻量级伴侣应用，在键盘 Touch Bar 与顶部菜单栏实时展示 **OpenAI Codex**、**Claude Code**、**Antigravity (`agy`)** 三个 AI 编程智能体的专属像素小人动画、运行状态与实时剩余额度。无物理 Touch Bar 的 Mac 也会自动降级为轻量顶部菜单栏监控模式。

<p align="center">
  <img src="assets/demo.gif" width="420" alt="AgentTouchBar 实机演示" />
  <br />
  <sub>实机演示（<a href="assets/demo.mp4">查看 1080p 带配乐高清视频</a>）</sub>
</p>

## 亮点特性

- **三个专属 14×14 品牌像素小人**：
  - **Codex**：OpenAI 翡翠绿 `>_` 终端代码小机器人（屏幕终端光标优雅闪烁 / 小脚交替迈步）
  - **Claude**：立体暖橘 Clawd 小蟹（空闲飘 `z` 打盹 / 工作中轻快迈步 / 待确认举手闪 `!`）
  - **Antigravity**：蓝紫太空小猫（荧光青护目镜微光扫动 / 尾巴尖轻摆 / 偶尔眨眼）
- **左右分区独立舞台，零遮挡**：
  - 左侧专属暗色小窝舞台：工作时小人在小窝内平滑左右漫步、碰壁转身，空闲时平滑归位居中乖巧待机；
  - 右侧独立信息区：名称 + 呼吸状态灯 + 迷你额度进度条（剩余 `< 45%` 变琥珀黄，`< 20%` 变警示红）+ 剩余百分比。
- **三家实时状态 & 真实剩余额度（零额外 Token、零高危 Cookie）**：
  - **Codex**（开箱即用，无需装钩子）：按 `mtime` 缓存读取本地 `~/.codex/sessions/` 最新会话内的 `rate_limits` 额度与活跃状态；
  - **Claude Code**：通过官方 `statusLine` 与生命周期 Hooks 同步 `5h` / `7d` 剩余额度、重置时间与运行状态；
  - **Antigravity**：通过官方 `statusLine` 与非拦截型 Hooks（`SessionStart`/`PreInvocation`/`PostToolUse`/`PostInvocation`/`Stop`）同步 `5h` / `7d` 剩余额度与状态。
- **原生极致轻量**：
  - 纯 Swift + Objective-C 原生通用二进制（Universal Binary，同时支持 Intel 与 Apple Silicon M1/M2），无 Electron，内存仅约 **~23 MB**；
  - 采用 macOS 原生 `libproc` 进程内扫描（**0 子进程**）、`CGImage` 像素帧预缓存、脏检查按需重绘与自适应帧率（工作中 10 FPS / 全空闲 1 FPS / 收起或息屏 0 FPS 休眠）。

## 环境要求

- macOS 13+（支持 Intel 与 Apple Silicon M1/M2 带物理 Touch Bar 的 MacBook Pro；无 Touch Bar 机型自动运行顶部菜单栏模式）
- 从源码编译需要 Xcode Command Line Tools（`xcode-select --install`）

## 快速安装

### 方式一：直接下载预编译包（推荐）

1. 前往 [GitHub Releases](https://github.com/yanghuanicon/agent-touchbar/releases/latest) 下载最新的 `AgentTouchBar-v*-macos-universal.zip`。
2. 解压后将 `AgentTouchBar.app` 拖入「应用程序（`/Applications`）」。
3. 由于使用本地自签名（未做 Apple 公证），首次运行前清理隔离属性并启动：
   ```bash
   xattr -dr com.apple.quarantine /Applications/AgentTouchBar.app
   open /Applications/AgentTouchBar.app
   ```
4. （可选，仅 Claude Code / Antigravity 需要；Codex 开箱即用）运行内置的无损钩子安装脚本（写入前自动备份原配置）：
   ```bash
   python3 /Applications/AgentTouchBar.app/Contents/Resources/Scripts/install-hooks.py
   ```

### 方式二：从源码编译

```bash
git clone https://github.com/yanghuanicon/agent-touchbar.git
cd agent-touchbar

# 1. 编译并打包为通用二进制 AgentTouchBar.app（本地快速单架构编译可加 --native）
bash build.sh

# 2. 安装到「应用程序」
cp -R build/AgentTouchBar.app /Applications/AgentTouchBar.app

# 3. （可选）无损接入本地状态与额度采集钩子（自动备份原配置）
python3 Scripts/install-hooks.py

# 4. 启动应用
open /Applications/AgentTouchBar.app
```

## 常用操作

- **收起 / 展开 Touch Bar**：点 Touch Bar 左上角 `✕` 可切回普通触控栏；点右侧 Control Strip 的三小只彩色像素图标随时展开。
- **点击任意小人卡片**：小人原地开心跳一下，并自动切回对应终端/应用窗口。
- **顶部菜单栏图标**：
  - 查看三家完整 `5h` / `7d` 剩余额度、模型名与精确重置时间
  - 一键切换 **演示模式**（预览三只小人全部动画）
  - 一键开关 **开机自动启动**
- **无损卸载钩子与开机自启**：
  ```bash
  python3 Scripts/uninstall-hooks.py
  ```

## 录制演示模式（可选）

如需临时展示指定额度或工作动画（不修改真实数据），可创建 `~/.agent-touchbar/override.json`：

```json
{
  "claude": { "state": "working", "primaryRemainingPercent": 20, "primaryQuotaText": "5h 20%" },
  "agy": { "state": "working" },
  "codex": { "state": "idle", "primaryRemainingPercent": 5, "primaryQuotaText": "5h 5%" }
}
```

删除该文件或在菜单栏点击「恢复真实数据」即可 2 秒内热恢复真实状态。

## 参与贡献

欢迎提交 Issue 和 Pull Request！本地开发环境与代码结构说明请参考 [CONTRIBUTING.md](CONTRIBUTING.md)。

## License

[MIT](LICENSE)
