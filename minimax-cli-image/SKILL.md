---
name: minimax-cli-image
description: 使用本地 mmx CLI 生成图片。适用于本机已安装并认证 mmx，且需要用 prompt 文本、prompt 文件或 batch.json 批量生成配图的场景。
---

# Minimax CLI Image

使用本地 `mmx image generate` 执行单图或批量图片生成。

## 触发条件

- 用户明确要用 `minimax cli`、`mmx-cli`、`mmx` 生图
- 已有 `prompt-cover.md`、`images-prompt.md`、`batch.json` 等文件，需要直接执行
- API key 路线不可用，但本机已配置 `mmx` 认证

## 前置条件

- 本机已安装 `mmx`
- `mmx auth status` 通过

## 支持的输入

### 1. 单条 prompt 文本

示例：

```bash
bash scripts/run.sh --input "Create a blueprint-style orchestration cover" --out-dir ./images --out-prefix cover
```

### 2. prompt 文件路径

适合：

- `prompt-cover.md`
- `prompt-01-xxx.md`
- `images-prompt.md`

示例：

```bash
bash scripts/run.sh --input ./prompt-cover.md --out-dir ./images --out-prefix cover
```

### 3. 批量任务文件

支持 `batch.json`，可读取：

- `id`
- `promptFiles`
- `prompt`
- `image`
- `outDir`
- `outPrefix`

示例：

```bash
bash scripts/run.sh --input ./batch.json
```

## 执行逻辑

1. 检查 `mmx` 是否存在
2. 检查 `mmx auth status` 是否可用
3. 解析输入
4. 逐项执行：

```bash
mmx image generate --prompt "<prompt>" --out-dir "<dir>" --out-prefix "<prefix>" --quiet --non-interactive
```

5. 汇总成功和失败结果

## 输出规则

- 如果传入 `--out`，自动拆分为输出目录和文件名前缀
- 如果传入 `--out-dir` / `--out-prefix`，直接使用
- 如果是 prompt 文件但未显式给输出位置：
  - `images-prompt.md` 默认输出到同级 `images/`
  - 其他 prompt 文件默认输出到文件同级目录
- 如果是原始文本且未显式给输出位置：
  - 默认输出到当前工作目录的 `images/`

## dry-run

支持 `--dry-run`。

示例：

```bash
bash scripts/run.sh --dry-run --input ./batch.json
```

效果：

- 仍然做 `mmx` 与认证预检查
- 不真正生成图片
- 打印解析出的任务和将要执行的命令

## 错误处理

- 单图失败：直接返回失败原因
- 批量失败：单项失败不中断后续任务，最后汇总结果
- 如果批量任务全部失败，脚本返回非零退出码
- 如果部分成功部分失败，脚本返回零并打印 mixed summary

## 文件

- `scripts/run.sh` - 主执行脚本

