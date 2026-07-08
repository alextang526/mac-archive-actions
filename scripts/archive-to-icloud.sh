#!/bin/zsh
set -euo pipefail

CONFIG_FILE="$HOME/Library/Application Support/MacArchiveActions/config.env"
if [[ -f "$CONFIG_FILE" ]]; then
  set -a
  source "$CONFIG_FILE"
  set +a
fi

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
TOOL="${ARCHIVE_TOOL_PATH:-$SCRIPT_DIR/archive-tool}"

if [[ ! -x "$TOOL" ]]; then
  /usr/bin/osascript -e 'display dialog "找不到 archive-tool。请先运行安装步骤。" with title "移入 iCloud 归档" buttons {"好"} default button "好" with icon stop'
  exit 1
fi

if [[ "$#" -eq 0 ]]; then
  /usr/bin/osascript -e 'display dialog "没有收到 Finder 传入的文件或文件夹。" with title "移入 iCloud 归档" buttons {"好"} default button "好" with icon stop'
  exit 1
fi

exec "$TOOL" icloud "$@"
