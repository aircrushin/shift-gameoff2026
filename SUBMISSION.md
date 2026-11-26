# 提交指南 · GitHub Game Off 2026

> 本文件只描述**你需要亲自完成**的账号操作。游戏源码、两个平台的导出包、ZIP、页面文案与披露材料都已在本目录中准备就绪。

## 关键时间（请自行复核官网）

- 提交截止：**2026 年 12 月 1 日 13:37 PST**（北京时间 12 月 2 日 05:37）
- 规则页：https://itch.io/jam/game-off-2026
- 源码必须放在公开 GitHub 仓库；itch.io 提交时必须附上仓库链接。
- 提交入口在 itch.io 活动页的 "Submit your game"。

## 第一步：建 GitHub 仓库并推送源码

在本目录（`artifacts/gameoff2026/`）执行。注意**不要**把整个 `D:/yidu` 推上去——本目录才是独立参赛项目。

```powershell
cd D:\yidu\artifacts\gameoff2026

git init
git add project.godot export_presets.cfg scenes scripts content assets tests README.md CREDITS.md AI-DISCLOSURE.md SUBMISSION.md licenses LICENSE
git commit -m "Add SHIFT: a two-perspective narrative game for Game Off 2026"
git branch -M main
git remote add origin https://github.com/<你的用户名>/<仓库名>.git
git push -u origin main
```

推送前请确认：

- [ ] 仓库是 **Public**（Game Off 要求源码公开）
- [ ] `build/` 与 `artifacts/` 不需要提交（体积大，可留在本地用于上传 itch.io）
- [ ] `.gitignore` 已排除 `.godot/`（本目录已提供）

## 第二步：上传 itch.io

1. 打开 https://itch.io/jam/game-off-2026 → **Submit your game** → **Create a new project**
2. 标题：`夜班 / SHIFT`
3. 简述（Short description）直接复制：

   > 一次换班，两种真相。按 Shift 在夜班与早班之间切换视角，拼出失物招领处里那句没说完的话。

4. 详细说明（Description）直接复制 `ITCH-PAGE.md` 的内容。
5. 分类：Genre → **Interactive Fiction** / **Narrative**；Tags 建议加：`gameoff2026`, `shift`, `narrative`, `interactive-fiction`, `godot`, `chinese`, `singleplayer`
6. 上传文件：
   - `build/Shift-Web.zip` → 勾选 **"This file will be played in the browser"**，平台选 Web
   - `build/Shift-Windows.zip` → 平台选 Windows
7. 在页面里填 "Source code" 为你的 GitHub 仓库 URL。
8. AI 使用说明：把 `AI-DISCLOSURE.md` 的内容贴到页面的 "Additional notes" 或详细说明末尾；提交问卷里如询问 AI 使用，选"是"并指向该文件。
9. 点击 **Publish / Submit to jam**。

## 第三步：提交后自查

- [ ] itch.io 页面公开可访问
- [ ] 浏览器版本地可玩（用无痕窗口测一次，确认音频与 Shift 键）
- [ ] Windows 版解压后 `Shift.exe` 可运行
- [ ] GitHub 仓库公开，`README.md` 可见，源码齐全
- [ ] itch.io 项目已关联到 Game Off 2026 jam

## 常见坑

- **itch.io 网页版不能直接双击 index.html**：浏览器对本地 `file://` 的 WASM 有限制，用本地服务器或 itch.io 自带托管即可。
- **Shift 键**：浏览器里 Shift 不会被 Godot 拦截；若按 Shift 无反应，先点一下游戏画面取得焦点。
- **存档位置**：Windows 在 `%APPDATA%\ShiftGame\`；itch.io 网页版存档在浏览器 IndexedDB。
