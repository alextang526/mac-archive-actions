#!/bin/zsh
set -euo pipefail

APP_NAME="MacArchiveActions"
INSTALL_DIR="$HOME/Library/Application Support/$APP_NAME"
CONFIG_FILE="$INSTALL_DIR/config.env"
SERVICES_DIR="$HOME/Library/Services"
LOG_DIR="$HOME/Library/Logs/MacArchiveActions"
ICLOUD_ROOT="$HOME/Library/Mobile Documents/com~apple~CloudDocs/文件归档"
EXTERNAL_ROOT=""

if [[ -f "$CONFIG_FILE" ]]; then
  source "$CONFIG_FILE"
  ICLOUD_ROOT="${ICLOUD_ARCHIVE_ROOT:-$ICLOUD_ROOT}"
  EXTERNAL_ROOT="${EXTERNAL_ARCHIVE_ROOT:-$EXTERNAL_ROOT}"
fi

lines=()

add_status() {
  local ok="$1"
  local message="$2"
  if [[ "$ok" == "yes" ]]; then
    lines+=("OK  $message")
  else
    lines+=("!!  $message")
  fi
}

[[ -x "$INSTALL_DIR/archive-tool" ]] && add_status yes "archive-tool 已安装" || add_status no "archive-tool 未安装"
[[ -x "$INSTALL_DIR/archive-to-icloud.sh" ]] && add_status yes "iCloud 快速操作脚本已安装" || add_status no "iCloud 快速操作脚本未安装"
[[ -x "$INSTALL_DIR/archive-to-external.sh" ]] && add_status yes "外置硬盘快速操作脚本已安装" || add_status no "外置硬盘快速操作脚本未安装"
[[ -f "$CONFIG_FILE" ]] && add_status yes "配置文件存在：$CONFIG_FILE" || add_status no "配置文件不存在"
[[ -d "$SERVICES_DIR/移入 iCloud 归档.workflow" ]] && add_status yes "Finder 快速操作：移入 iCloud 归档" || add_status no "缺少 Finder 快速操作：移入 iCloud 归档"
[[ -d "$SERVICES_DIR/移入外置硬盘归档.workflow" ]] && add_status yes "Finder 快速操作：移入外置硬盘归档" || add_status no "缺少 Finder 快速操作：移入外置硬盘归档"
[[ -d "$HOME/Library/Mobile Documents/com~apple~CloudDocs" ]] && add_status yes "iCloud Drive 本地目录可见" || add_status no "iCloud Drive 本地目录不可见"
add_status yes "iCloud 归档根目录：$ICLOUD_ROOT"
if [[ -n "$EXTERNAL_ROOT" && -d "$EXTERNAL_ROOT" ]]; then
  add_status yes "外置硬盘归档文件夹可见：$EXTERNAL_ROOT"
else
  add_status no "外置硬盘归档文件夹不可见：${EXTERNAL_ROOT:-未设置}"
fi
if [[ -n "$EXTERNAL_ROOT" && -w "$EXTERNAL_ROOT" ]]; then
  add_status yes "外置硬盘归档文件夹可写"
else
  add_status no "外置硬盘归档文件夹不可写或未插入"
fi

mkdir -p "$LOG_DIR"
[[ -w "$LOG_DIR" ]] && add_status yes "日志目录可写：$LOG_DIR" || add_status no "日志目录不可写：$LOG_DIR"

summary="$(printf "%s\n" "${lines[@]}")"
/usr/bin/osascript <<APPLESCRIPT
display dialog "$summary" with title "检查归档工具安装" buttons {"好"} default button "好" with icon note
APPLESCRIPT
