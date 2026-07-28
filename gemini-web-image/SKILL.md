---
name: gemini-web-image
description: 使用 Gemini Web 生图的包装 skill。面向 vibe-writer 的配图流程，内部依赖全局 skill `baoyu-danger-gemini-web`，适用于 Gemini Web 登录态可用、希望直接用 Gemini Web 生成单图或参考图变体的场景。
---

# Gemini Web Image

这是一个面向 `vibe-writer` 的薄包装 skill。

它**不复制** Gemini Web 的底层实现，而是复用全局 skill：

- `baoyu-danger-gemini-web`

依赖来源项目：

- `https://github.com/JimLiu/baoyu-skills.git`

## 适用场景

- 用户希望直接使用 Gemini Web 生图
- 本机已经有 Gemini Web 登录态
- 需要单张图片生成
- 需要带参考图的 Gemini Web 变体生成
- API key 路线不可用，但浏览器登录态可用

## 不适用场景

- 需要本地 CLI 批量稳定出图
  - 用 `minimax-cli-image`
- 需要 API 驱动的大批量配图
  - 用 `article-batch-illustration` 或 `baoyu-image-gen`

## 依赖说明

本 skill 依赖以下全局 skill 已安装并可用：

- `/home/fenghaolin/.agents/skills/baoyu-danger-gemini-web/SKILL.md`

底层能力来自 `baoyu-skills` 项目的 `baoyu-danger-gemini-web`：

- reverse-engineered Gemini Web API
- 支持文本生成
- 支持文生图
- 支持参考图输入
- 支持会话和 cookie 刷新

## 前置条件

- 已安装 `baoyu-danger-gemini-web`
- 已同意其 consent 流程
- 本机 Chrome / Chromium 可用于 Gemini Web 登录

## 使用方式

### 1. 文生图

将 prompt 直接交给底层 Gemini Web skill：

```bash
bun /home/fenghaolin/.agents/skills/baoyu-danger-gemini-web/scripts/main.ts --prompt "A calm editorial technology cover image" --image out.png
```

### 2. 从 prompt 文件生图

```bash
bun /home/fenghaolin/.agents/skills/baoyu-danger-gemini-web/scripts/main.ts --promptfiles prompt-cover.md --image out.png
```

### 3. 参考图变体

```bash
bun /home/fenghaolin/.agents/skills/baoyu-danger-gemini-web/scripts/main.ts --prompt "Create a cleaner variation" --reference ref.png --image out.png
```

## 路由原则

在 `vibe-illustrator` 中，这个 skill 适合作为：

- “Gemini Web 配图”
- “浏览器登录态生图”
- “单图 / 变体优先”

的执行选项。

## 注意事项

- 该 skill 依赖 Gemini Web 登录态，不是纯 API 模式
- 首次或 cookie 失效时，可能需要执行 `--login`
- 因底层依赖 `baoyu-danger-gemini-web`，请不要在此目录复制其实现代码，避免双份维护
