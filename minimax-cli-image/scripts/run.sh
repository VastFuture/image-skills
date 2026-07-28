#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  bash scripts/run.sh --input <text|file> [--out <path> | --out-dir <dir> --out-prefix <prefix>] [--dry-run]

Options:
  --input, -i       Prompt text, prompt file path, or batch.json path
  --out             Full output path for single-image mode
  --out-dir         Output directory
  --out-prefix      Output filename prefix without extension
  --dry-run         Parse and print commands without generating images
  --help, -h        Show help
EOF
}

log() {
  printf '%s\n' "$*"
}

fail() {
  printf 'ERROR: %s\n' "$*" >&2
  exit 1
}

resolve_mmx() {
  if command -v mmx >/dev/null 2>&1; then
    command -v mmx
    return 0
  fi

  local candidate
  candidate="$(find "${HOME}/.nvm/versions/node" -path '*/bin/mmx' 2>/dev/null | sort | tail -1 || true)"
  if [[ -n "$candidate" ]]; then
    printf '%s\n' "$candidate"
    return 0
  fi

  return 1
}

require_mmx() {
  MMX_BIN="$(resolve_mmx)" || fail "mmx CLI not found. Install and authenticate mmx before using minimax-cli-image."
  PATH="$(dirname "$MMX_BIN"):$PATH"
  export PATH
  if ! "$MMX_BIN" auth status >/dev/null 2>&1; then
    fail "mmx auth status failed. Run mmx auth login before generating images."
  fi
}

python_extract_tasks() {
  python3 - "$INPUT" "${OUT_PATH:-}" "${OUT_DIR:-}" "${OUT_PREFIX:-}" <<'PY'
import base64
import json
import os
import re
import sys
from pathlib import Path

input_value = sys.argv[1]
out_path = sys.argv[2]
out_dir_override = sys.argv[3]
out_prefix_override = sys.argv[4]
cwd = Path.cwd()

def emit(task_id, prompt, out_dir, out_prefix):
    if not prompt or not prompt.strip():
        return
    prompt_b64 = base64.b64encode(prompt.encode("utf-8")).decode("ascii")
    print("\t".join([task_id, str(out_dir), out_prefix, prompt_b64]))

def sanitize_name(value, fallback="image"):
    clean = re.sub(r"[^A-Za-z0-9._-]+", "-", value).strip("-._")
    return clean or fallback

def derive_single_output(default_dir, default_prefix):
    if out_path:
        p = Path(out_path)
        return p.parent, p.stem
    if out_dir_override and out_prefix_override:
        return Path(out_dir_override), out_prefix_override
    if out_dir_override:
        return Path(out_dir_override), default_prefix
    if out_prefix_override:
        return default_dir, out_prefix_override
    return default_dir, default_prefix

def parse_multi_prompt(text):
    pattern = re.compile(r'^\s*(?:图片|图|image)\s*([0-9]+)\s*[:：]\s*(.*)$', re.IGNORECASE | re.MULTILINE)
    matches = list(pattern.finditer(text))
    if not matches:
        return None
    items = []
    for index, match in enumerate(matches):
        start = match.end()
        end = matches[index + 1].start() if index + 1 < len(matches) else len(text)
        first_line = match.group(2).strip()
        rest = text[start:end].strip()
        prompt = "\n".join(part for part in [first_line, rest] if part).strip()
        items.append((match.group(1), prompt))
    return items

input_path = Path(input_value)
if input_path.exists():
    if input_path.suffix.lower() == ".json":
        batch_file = input_path.resolve()
        data = json.loads(batch_file.read_text(encoding="utf-8"))
        if isinstance(data, dict):
          tasks = data.get("tasks", [])
        elif isinstance(data, list):
          tasks = data
        else:
          raise SystemExit("Unsupported batch.json structure")
        if not isinstance(tasks, list) or not tasks:
          raise SystemExit("No tasks found in batch.json")
        for idx, task in enumerate(tasks, start=1):
            if not isinstance(task, dict):
                raise SystemExit(f"Task {idx} is not an object")
            task_id = str(task.get("id") or f"task-{idx}")
            batch_dir = batch_file.parent
            prompt = ""
            prompt_files = task.get("promptFiles") or []
            if prompt_files:
                parts = []
                for rel in prompt_files:
                    file_path = (batch_dir / rel).resolve()
                    parts.append(file_path.read_text(encoding="utf-8").strip())
                prompt = "\n\n".join(part for part in parts if part).strip()
            elif task.get("prompt"):
                prompt = str(task["prompt"]).strip()
            else:
                raise SystemExit(f"Task {task_id} is missing promptFiles or prompt")
            image_path = task.get("image")
            task_out_dir = task.get("outDir")
            task_out_prefix = task.get("outPrefix")
            if image_path:
                resolved = (batch_dir / image_path).resolve()
                out_dir = resolved.parent
                out_prefix = resolved.stem
            else:
                out_dir = (batch_dir / task_out_dir).resolve() if task_out_dir else (cwd / "images")
                out_prefix = task_out_prefix or sanitize_name(task_id, f"image_{idx:02d}")
            emit(task_id, prompt, out_dir, out_prefix)
    else:
        file_path = input_path.resolve()
        text = file_path.read_text(encoding="utf-8").strip()
        multi = parse_multi_prompt(text)
        if multi:
            default_dir = file_path.parent / "images" if file_path.name == "images-prompt.md" else file_path.parent
            for idx, (_, prompt) in enumerate(multi, start=1):
                out_dir, out_prefix = derive_single_output(default_dir, f"image_{idx:02d}")
                emit(f"image_{idx:02d}", prompt, out_dir, out_prefix)
        else:
            if file_path.name == "images-prompt.md":
                default_dir = file_path.parent / "images"
            else:
                default_dir = file_path.parent
            default_prefix = sanitize_name(file_path.stem, "image_01")
            out_dir, out_prefix = derive_single_output(default_dir, default_prefix)
            emit(out_prefix, text, out_dir, out_prefix)
else:
    default_dir = Path(out_dir_override) if out_dir_override else (cwd / "images")
    default_prefix = out_prefix_override or "image_01"
    out_dir, out_prefix = derive_single_output(default_dir, default_prefix)
    emit(out_prefix, input_value, out_dir, out_prefix)
PY
}

run_one() {
  local task_id="$1"
  local out_dir="$2"
  local out_prefix="$3"
  local prompt="$4"

  mkdir -p "$out_dir"
  local -a cmd=("$MMX_BIN" image generate --prompt "$prompt" --out-dir "$out_dir" --out-prefix "$out_prefix" --quiet --non-interactive)

  if [[ "$DRY_RUN" == "1" ]]; then
    log "[dry-run] id=${task_id} out_dir=${out_dir} out_prefix=${out_prefix}"
    printf '[dry-run] cmd='
    printf '%q ' "${cmd[@]}"
    printf '\n'
    return 0
  fi

  if "${cmd[@]}" >/tmp/minimax-cli-image.stdout 2>/tmp/minimax-cli-image.stderr; then
    log "[ok] ${task_id} -> ${out_dir}/${out_prefix}"
    return 0
  fi

  local err
  err="$(tr '\n' ' ' </tmp/minimax-cli-image.stderr | sed 's/  */ /g' | cut -c1-400)"
  log "[failed] ${task_id}: ${err}"
  return 1
}

INPUT=""
OUT_PATH=""
OUT_DIR=""
OUT_PREFIX=""
DRY_RUN="0"
MMX_BIN=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --input|-i)
      INPUT="${2:-}"
      shift 2
      ;;
    --out)
      OUT_PATH="${2:-}"
      shift 2
      ;;
    --out-dir)
      OUT_DIR="${2:-}"
      shift 2
      ;;
    --out-prefix)
      OUT_PREFIX="${2:-}"
      shift 2
      ;;
    --dry-run)
      DRY_RUN="1"
      shift
      ;;
    --help|-h)
      usage
      exit 0
      ;;
    *)
      fail "Unknown argument: $1"
      ;;
  esac
done

[[ -n "$INPUT" ]] || fail "--input is required"

require_mmx

TASKS_RAW="$(python_extract_tasks)" || fail "Failed to parse input"
[[ -n "$TASKS_RAW" ]] || fail "No tasks parsed from input"

SUCCESS=0
FAILED=0

while IFS=$'\t' read -r task_id out_dir out_prefix prompt_b64; do
  [[ -n "$task_id" ]] || continue
  prompt="$(printf '%s' "$prompt_b64" | python3 -c 'import base64,sys; print(base64.b64decode(sys.stdin.read()).decode("utf-8"))')"
  if run_one "$task_id" "$out_dir" "$out_prefix" "$prompt"; then
    SUCCESS=$((SUCCESS + 1))
  else
    FAILED=$((FAILED + 1))
  fi
done <<< "$TASKS_RAW"

log ""
log "Summary: success=${SUCCESS} failed=${FAILED}"

if [[ "$FAILED" -gt 0 && "$SUCCESS" -eq 0 ]]; then
  exit 1
fi

exit 0
