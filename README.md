# 夜班 / SHIFT

> GitHub Game Off 2026 参赛作品。主题 **SHIFT**：一次换班，两种真相。

一段发生在河川站失物招领处的短篇互动叙事。夜班的人在末班车后下班，早班的人在天亮前接手；他们从不碰面，只靠一本交班簿和几件失物说话。

**你按 Shift 切换视角。** 夜班看到的桌面和早班看到的桌面并不一样；有些线索只有在另一半视角里才读得懂。拼出两个班次之间的那句话，再决定交班簿上写什么。

- 约 10–15 分钟，3 幕，2 个结局
- 离线、无账户、无广告、无数据收集、无运行时 AI
- Godot 4.7.2 / Compatibility 渲染，Windows 与浏览器可玩

## 获取与运行

| 平台 | 文件 | 运行方式 |
|---|---|---|
| Windows 10/11 | `build/Shift-Windows.zip` | 解压后双击 `Shift.exe` |
| 浏览器 | `build/Shift-Web.zip` | 解压后用本地静态服务器打开 `index.html`（浏览器通常不允许直接以 `file://` 运行 WebAssembly） |

浏览器版本地启动示例：

```powershell
cd build/web
python -m http.server 8080
# 打开 http://localhost:8080
```

## 操作

| 操作 | 鼠标 | 键盘 |
|---|---|---|
| 推进对白 | 点"继续" | Space / Enter |
| 切换视角 | 点顶部"Shift 切换视角" | **Shift** |
| 观察物件 | 点击桌上的物件 | Tab 聚焦，Enter 激活 |
| 作出决定 | 点底部选项 | 数字 1–2 |
| 查看线索 | 顶部"线索" | 顶部按钮 |
| 暂停 | 顶部"暂停" | Esc |
| 全屏 | 窗口菜单 | F11 由浏览器/Godot 处理 |

提示分两条线给出：每个视角底部会显示当前最值得先看的一处。 lenses 之间需要互相印证——早班读懂的条件，往往藏在夜班听过的那句话里。

存档自动写入 `%APPDATA%\ShiftGame\shift_save.json`，主菜单可继续。设置写入同目录的 `shift_settings.json`。

## 主题诠释

SHIFT 在本作里有三层意思：

1. **换班** —— 两个班次交接，故事发生在交界的几分钟。
2. **切换** —— Shift 键在两个视角之间切换，同一场景呈现不同信息。
3. **转变** —— 两个人各自以为对方先走了；读懂另一半视角后，这个判断才发生转变。

玩法不是"找不同"：过程中的物件有前置条件，必须先把夜班的线索带到早班，再带回夜班，最后一幕才写得完交班簿。

## 工程

```text
project.godot               Godot 4.7.2 项目配置
scenes/Main.tscn            入口场景
scripts/ShiftModel.gd       剧情状态、线索前置条件、存档
scripts/ShiftStage.gd       背景、人物、可点击物件渲染
scripts/ShiftMain.gd        界面、流程、输入、音频
content/story.json          全部剧本与数据
assets/                     背景、角色、道具、音效、字体
tests/test_shift.gd         82 项剧情/存档断言
```

无头运行测试：

```powershell
$Godot = "C:\path\to\Godot_v4.7.2-stable_win64_console.exe"
& $Godot --headless --path . --editor --import
& $Godot --headless --path . --script tests/test_shift.gd
```

## 制作与授权

- 剧本、代码、关卡数据：本作为 Game Off 2026 新写。
- 背景 SVG、人物 SVG、道具 SVG、音乐与音效：复用自《已读》项目的自有素材，详见 `CREDITS.md` 与 `LICENSE-ASSETS.md`。
- 字体：Noto Sans CJK SC，SIL Open Font License 1.1，见 `licenses/OFL.txt`。
- AI 使用：详见 `AI-DISCLOSURE.md`。

## 已知边界

- 两个结局、三幕短篇，不是完整长篇。
- 浏览器版体积较大（WASM + 打包资源约 56 MB 解压前），首次加载需要等待。
- 无手柄支持；键盘与鼠标完整可玩。
