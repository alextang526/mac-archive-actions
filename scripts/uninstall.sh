#!/bin/zsh
set -euo pipefail

APP_NAME="MacArchiveActions"
INSTALL_DIR="$HOME/Library/Application Support/$APP_NAME"
SERVICES_DIR="$HOME/Library/Services"

/usr/bin/osascript <<APPLESCRIPT
display dialog "将删除归档工具和两个 Finder 快速操作。\n\n不会删除已经归档的文件，也不会删除日志。\n\n是否继续？" with title "卸载归档工具" buttons {"取消", "卸载"} default button "卸载" cancel button "取消" with icon caution
APPLESCRIPT

rm -rf "$INSTALL_DIR"
rm -rf "$SERVICES_DIR/移入 iCloud 归档.workflow"
rm -rf "$SERVICES_DIR/移入外置硬盘归档.workflow"

/usr/bin/osascript -e 'display dialog "已卸载归档工具。\n\n日志仍保留在：~/Library/Logs/MacArchiveActions/archive.log" with title "卸载归档工具" buttons {"好"} default button "好" with icon note'
