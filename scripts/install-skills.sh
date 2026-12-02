#!/usr/bin/env bash
# Link this repo's skills (.agents/skills/<name>/SKILL.md) into global skill folders,
# so they work in sessions started in any repo.
# Usage: scripts/install-skills.sh [--skill <name>]... [target-dir]...
# With no target dirs, links into ~/.agents/skills and ~/.claude/skills.
# Safe to re-run: replaces existing symlinks, never touches real files or folders.
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
SKILLS_DIR="$REPO/.agents/skills"

available_skills=$(
  for dir in "$SKILLS_DIR"/*/; do
    if [[ -f "$dir/SKILL.md" ]]; then basename "$dir"; fi
  done
)

requested=()
targets=()
while (($#)); do
  case "$1" in
    --skill)
      if (($# < 2)); then
        echo "error: --skill needs a name" >&2
        exit 1
      fi
      requested+=("$2")
      shift 2
      ;;
    --skill=*)
      requested+=("${1#--skill=}")
      shift
      ;;
    -h | --help)
      sed -n '2,6p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      targets+=("$1")
      shift
      ;;
  esac
done

if ((${#targets[@]} == 0)); then
  targets=("$HOME/.agents/skills" "$HOME/.claude/skills")
fi

skills=()
if ((${#requested[@]})); then
  for skill in "${requested[@]}"; do
    if ! grep -Fxq -- "$skill" <<<"$available_skills"; then
      echo "error: unknown skill: $skill" >&2
      echo "available skills:" >&2
      printf '  %s\n' $available_skills >&2
      exit 1
    fi
    skills+=("$skill")
  done
else
  while IFS= read -r skill; do
    if [[ -n "$skill" ]]; then skills+=("$skill"); fi
  done <<<"$available_skills"
fi

for dir in "${targets[@]}"; do
  mkdir -p "$dir"
  dir="$(cd "$dir" && pwd)"
  for s in "${skills[@]}"; do
    dst="$dir/$s"
    if [[ -e "$dst" && ! -L "$dst" ]]; then
      echo "skip: $dst exists and is not a symlink"
      continue
    fi
    ln -sfn "$SKILLS_DIR/$s" "$dst"
    echo "link: $dst"
  done
done
