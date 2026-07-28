---
name: vibe-illustrator
description: 文章配图调度中心。根据文章类型和用户需求，智能调度最合适的配图方案。当用户说"配图"、"生成图片"、"为文章配图"时触发。
---

# Vibe Illustrator - 文章配图调度

## 触发条件

- 用户说"配图"、"生成图片"、"为文章配图"
- 写作流程中文章审核通过后需要配图
- 用户要求为特定文章/内容生成配图

## ⚠️ 前置配置检查

**重要**：在进入配图流程前，必须先检查用户可用的配置，根据配置情况推荐合适的方案。

### 检查步骤

**Step 0: 配置检查**（在 Step 1 之前执行）

| 优先级 | 技能 | 检查方式 | 可用时推荐 |
|--------|------|----------|------------|
| 1 | baoyu-image-gen | 检查 `.env` 中是否有 API Key | 推荐给所有人（最通用） |
| 2 | minimax-cli-image | 执行 `mmx auth status` | 有 mmx + 已有 prompt 文件时 |
| 3 | gemini-web-image | 检查 baoyu-danger-gemini-web | 需要单图变体时 |

**检查逻辑**：
1. 依次检查上述配置，按优先级排序
2. 检查结果记录"可用的配图方案"
3. 如果全部不可用，告知用户配置缺失并给出配置路径，**不要直接执行**

### 配置层级说明

#### baoyu-image-gen（最通用）

支持三种 API 提供商，配置层级如下：

| 层级 | 位置 | 说明 |
|------|------|------|
| 🥇 用户级 | `~/.baoyu-skills/.env` | 推荐，新手首选 |
| 🥈 项目级 | `.baoyu-skills/.env` | 仅当前项目生效 |
| 🥉 技能级 | `~/.baoyu-skills/baoyu-image-gen/EXTEND.md` | 高级自定义 |

**支持的 API Key**：
- `OPENAI_API_KEY` - DALL-E 3/2
- `GOOGLE_API_KEY` - Imagen 3
- `DASHSCOPE_API_KEY` - 通义万相

#### minimax-cli-image（本地 CLI）

**配置**：无需配置 Key，需要安装 mmx CLI 并登录
```bash
# 检查状态
mmx auth status

# 登录（如未登录）
mmx auth login
```

#### gemini-web-image（Web 登录态）

**配置**：
1. 安装 `baoyu-danger-gemini-web`
2. 完成 Gemini Web 登录授权
3. 本机 Chrome 可用于自动化

### 快速配置模板

**推荐：统一配置目录**：
```bash
mkdir -p ~/.vibe-writer/config
cat > ~/.vibe-writer/config/.env <<'EOF'
# 至少选择一种
OPENAI_API_KEY=your-openai-key      # DALL-E 生图
GOOGLE_API_KEY=your-google-key      # Imagen 生图
DASHSCOPE_API_KEY=your-dashscope-key # 通义万相
GEMINI_API_KEY=your-gemini-key      # Gemini
EOF
```

**兼容旧配置（仍可用）**：
```bash
mkdir -p ~/.baoyu-skills
cat >> ~/.baoyu-skills/.env <<'EOF'
OPENAI_API_KEY=your-openai-key
GOOGLE_API_KEY=your-google-key
EOF
```

**项目级配置（仅当前项目生效）**：
```bash
mkdir -p .vibe-writer/config
cat >> .vibe-writer/config/.env <<'EOF'
OPENAI_API_KEY=your-openai-key
EOF
```

**获取 API Key**：
- OpenAI: https://platform.openai.com/api-keys
- Google AI: https://aistudio.google.com/app/apikey
- 阿里云: https://dashscope.console.aliyun.com/

### 配置缺失时的提示

```
⚠️ 未检测到任何可用的生图配置

请至少配置以下之一：

🥇 统一配置目录（推荐）：
  文件：~/.vibe-writer/config/.env
  内容（至少一种）：
  OPENAI_API_KEY=your-key
  GOOGLE_API_KEY=your-key
  DASHSCOPE_API_KEY=your-key
  GEMINI_API_KEY=your-key

🥈 旧配置目录（兼容）：
  文件：~/.baoyu-skills/.env
  内容：同上

🥉 minimax CLI：
  运行 mmx auth login

获取 API Key：
- OpenAI: https://platform.openai.com/api-keys
- Google: https://aistudio.google.com/app/apikey
- 阿里云: https://dashscope.console.aliyun.com/

配置后请重新触发配图流程。
```

### 输出规范

配置检查后，列出所有可用的配图方案供用户选择：

```
请选择配图方案：

可用的方案：
- [1] baoyu-image-gen（API 生图，支持 OpenAI/Google/DashScope）
- [2] minimax-cli-image（本地 CLI，mmx 已登录）

不可用的方案（缺少配置）：
- [3] gemini-web-image（需安装 baoyu-danger-gemini-web）

请输入序号选择方案，或告诉我您的配图需求（张数/风格）我来推荐。
```

**规则**：
- 可用的方案正常列出，不可用的方案标注缺失原因
- 如果只有 1 个可用方案，直接使用但告知用户
- 用户可以忽略不可用方案，也可以选择先去配置

## 配图规范

### 强制规则
- **封面图**：每篇文章必须生成，简体中文文字
- **内容图**：0-2张，仅在有数据对比或复杂架构时使用
- **禁止**：堆砌图片、使用纯英文图片、引用不可编辑的素材

### 封面图配色建议
| 文章类型 | 推荐配色 |
|----------|----------|
| 技术文章 | 蓝紫渐变 |
| 产品分析 | 暖色调 |
| 商业报告 | 深蓝金色 |
| 生活随笔 | 柔和暖色 |

## 工作流程


```
用户需求分析
    ↓
┌─────────────────┐
│ 快速配图方案    │ ← 1-3张简单配图
│ (gemini-image) │
└─────────────────┘
    ↓
┌─────────────────────┐
│ Gemini Web 配图方案 │ ← 单图 / 变体 / 登录态可用
│ (gemini-web-image)  │
└─────────────────────┘
    ↓
┌─────────────────────┐
│ 本地 CLI 配图方案   │ ← 已有 prompt 文件 / batch.json
│ (minimax-cli-image) │
└─────────────────────┘
    ↓
┌─────────────────────┐
│ 批量配图方案        │ ← 每段落生成配图
│ (article-batch-    │
│  illustration)     │
└─────────────────────┘
    ↓
┌─────────────────────┐
│ 高级配图方案        │ ← Type×Style 风格化配图
│ (baoyu-article-    │
│  illustrator)      │
└─────────────────────┘
    ↓
用户选择方案 → 执行 → 输出文档
```

## 配图方案对比

| 方案 | 适用场景 | 输出 | 复杂度 |
|------|----------|------|--------|
| 快速配图 | 时间紧、1-3张头图 | gemini-image | ⭐ |
| Gemini Web 配图 | 已有 Gemini Web 登录态、需要单图或参考图变体 | gemini-web-image | ⭐⭐ |
| 本地 CLI 配图 | 本机已配置 mmx、已有 prompt 文件或 batch.json | minimax-cli-image | ⭐⭐ |
| 批量配图 | 长文章、每段配图 | article-batch-illustration | ⭐⭐ |
| 高级配图 | 追求风格化、专业感 | baoyu-article-illustrator | ⭐⭐⭐ |

## 使用方式

### 引导流程

**Step 1: 了解需求**

用户需要回答：
1. 是什么类型的文章？（公众号/小红书/技术文档）
2. 需要几张配图？（1-3张 / 5-10张 / 更多）
3. 什么风格？（简约/科技/温暖/手绘/蓝图）
4. 有没有参考图片？

**Step 2: 选择方案**

列出所有可用和不可用的配图方案，让用户选择：

```
📋 配图方案列表：

可用 ✅：
1. baoyu-image-gen — API 生图（支持 OpenAI/Google/DashScope），适合 1-10 张
2. minimax-cli-image — 本地 CLI（mmx），适合批量稳定出图
3. gemini-web-image — Gemini Web 登录态，适合单图/变体

不可用 ❌：
4. article-batch-illustration — 批量段落配图（缺少 GEMINI_API_KEY）
5. baoyu-article-illustrator — 高级风格化配图（缺少下游凭证）

请选择方案序号，或描述需求让我推荐。
```

**规则**：
- 只列出配置检查后实际可用的方案为"可用"
- 不可用的方案也要列出，标注缺失原因
- 如果用户描述了需求（张数/风格），可以在可用方案中推荐最合适的
- 不要自动跳过选择，必须让用户确认

**Step 3: 执行配图**

调用对应的子技能执行配图。

**Step 4: 输出文档**

配图完成后，生成使用文档到 `docs/` 目录。

## 子技能说明

### 1. gemini-image (快速配图)
- 适用：快速生成 1-3 张配图
- 工具：Google Gemini API
- 使用：参见 `./gemini-image/SKILL.md`

### 2. article-batch-illustration (批量配图)
- 适用：为文章每个段落生成配图
- 工具：Gemini API
- 特点：自动分析文章结构，批量生成
- 使用：参见 `./article-batch-illustration/SKILL.md`

### 3. gemini-web-image (Gemini Web 配图)
- 适用：本机 Gemini Web 登录态可用，需要直接使用 Gemini Web 生成单图或参考图变体
- 工具：包装 skill，内部依赖 `baoyu-danger-gemini-web`
- 特点：不直接复制底层实现，复用 Gemini Web 登录态
- 使用：参见 `./gemini-web-image/SKILL.md`

### 4. minimax-cli-image (本地 CLI 配图)
- 适用：本机已安装并认证 `mmx`，需要直接执行 prompt 文件、原始 prompt 或 batch.json
- 工具：Minimax CLI / `mmx image generate`
- 特点：避开 API key，适合本地稳定批量产出
- 使用：参见 `./minimax-cli-image/SKILL.md`

### 5. baoyu-article-illustrator (高级配图)
- 适用：Type×Style 风格化配图
- 工具：支持多种 API
- 特点：infographic/flowchart/comparison 等多种类型
- 使用：参见 `./baoyu-article-illustrator/SKILL.md`

### 6. baoyu-image-gen (通用图片生成)
- 适用：任意图片生成需求
- 工具：OpenAI / Google / 阿里通义
- 使用：参见 `./baoyu-image-gen/SKILL.md`

### 7. baoyu-cover-image (封面图)
- 适用：生成文章/视频封面
- 工具：AI 图片生成
- 使用：参见 `./baoyu-cover-image/SKILL.md`

## 输出文档结构

配图完成后，在 `docs/` 目录生成：

```
docs/
└── images/
    └── [日期]-[主题]/
        ├── README.md          # 配图说明
        ├── 配图清单.md         # 图片列表和用途
        ├── prompt-*.md        # 各图片的提示词
        └── *.png              # 生成的图片
```

## 常见问题

**Q: 不知道选哪个方案？**
A: 问用户"需要几张配图？有没有时间要求？"

**Q: 配图风格怎么选？**
A: 科技类→蓝图/简约，情感类→温暖/手绘，数据类→信息图

**Q: 需要参考图片怎么办？**
A: 让用户提供参考图片路径，或从 baoyu-image-gen 找参考图功能
