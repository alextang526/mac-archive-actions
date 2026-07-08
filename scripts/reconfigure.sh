#!/bin/zsh
set -euo pipefail

APP_NAME="MacArchiveActions"
INSTALL_DIR="$HOME/Library/Application Support/$APP_NAME"
CONFIG_FILE="$INSTALL_DIR/config.env"
ICLOUD_DRIVE_ROOT="$HOME/Library/Mobile Documents/com~apple~CloudDocs"
ARCHIVE_FOLDER_NAME="文件归档"
ICLOUD_ROOT="$HOME/Library/Mobile Documents/com~apple~CloudDocs/$ARCHIVE_FOLDER_NAME"
EXTERNAL_ROOT=""

if [[ -f "$CONFIG_FILE" ]]; then
  source "$CONFIG_FILE"
  ICLOUD_ROOT="${ICLOUD_ARCHIVE_ROOT:-$ICLOUD_ROOT}"
  ARCHIVE_FOLDER_NAME="$(basename "$ICLOUD_ROOT")"
  EXTERNAL_ROOT="${EXTERNAL_ARCHIVE_ROOT:-${EXTERNAL_ROOT}}"
fi

ICLOUD_PARENT="$(/usr/bin/osascript <<APPLESCRIPT
set defaultFolder to POSIX file "$ICLOUD_DRIVE_ROOT"
set chosenFolder to choose folder with prompt "请选择 iCloud Drive 里的位置，用来放 iCloud 归档文件夹。" default location defaultFolder
POSIX path of chosenFolder
APPLESCRIPT
)"

if [[ -z "$ICLOUD_PARENT" || "$ICLOUD_PARENT" == *"\""* || "$ICLOUD_PARENT" == *$'\n'* ]]; then
  /usr/bin/osascript -e 'display dialog "iCloud 归档父目录不能为空，也不能包含英文双引号或换行。" with title "重新设置归档位置" buttons {"好"} default button "好" with icon stop'
  exit 1
fi
ICLOUD_PARENT_NORMALIZED="${ICLOUD_PARENT%/}"
ICLOUD_DRIVE_ROOT_NORMALIZED="${ICLOUD_DRIVE_ROOT%/}"
if [[ "$ICLOUD_PARENT_NORMALIZED" != "$ICLOUD_DRIVE_ROOT_NORMALIZED" && "$ICLOUD_PARENT_NORMALIZED" != "$ICLOUD_DRIVE_ROOT_NORMALIZED/"* ]]; then
  /usr/bin/osascript -e "display dialog \"iCloud 归档位置必须选择在 iCloud Drive 里面。\\n\\n请重新设置，并选择：$ICLOUD_DRIVE_ROOT\" with title \"重新设置归档位置\" buttons {\"好\"} default button \"好\" with icon stop"
  exit 1
fi

EXTERNAL_PARENT="$(/usr/bin/osascript <<APPLESCRIPT
set chosenFolder to choose folder with prompt "请选择外置硬盘上归档文件夹要放在哪里。工具会在这里创建归档文件夹。"
POSIX path of chosenFolder
APPLESCRIPT
)"

if [[ -z "$EXTERNAL_PARENT" || "$EXTERNAL_PARENT" == *"\""* || "$EXTERNAL_PARENT" == *$'\n'* ]]; then
  /usr/bin/osascript -e 'display dialog "外置硬盘归档父目录不能为空，也不能包含英文双引号或换行。" with title "重新设置归档位置" buttons {"好"} default button "好" with icon stop'
  exit 1
fi

ARCHIVE_FOLDER_NAME="$(/usr/bin/osascript <<APPLESCRIPT
set answer to display dialog "归档文件夹叫什么名字？" default answer "$ARCHIVE_FOLDER_NAME" with title "重新设置归档位置" buttons {"取消", "继续"} default button "继续" cancel button "取消"
text returned of answer
APPLESCRIPT
)"

if [[ -z "$ARCHIVE_FOLDER_NAME" || "$ARCHIVE_FOLDER_NAME" == *"/"* || "$ARCHIVE_FOLDER_NAME" == *":"* || "$ARCHIVE_FOLDER_NAME" == *"\""* || "$ARCHIVE_FOLDER_NAME" == *$'\n'* ]]; then
  /usr/bin/osascript -e 'display dialog "归档文件夹名称不能为空，也不能包含 /、:、英文双引号或换行。" with title "重新设置归档位置" buttons {"好"} default button "好" with icon stop'
  exit 1
fi

archive_root_for_parent() {
  local parent="$1"
  local folder_name="$2"
  parent="${parent%/}"
  if [[ -z "$parent" ]]; then
    printf "/%s\n" "$folder_name"
  else
    printf "%s/%s\n" "$parent" "$folder_name"
  fi
}

ICLOUD_ROOT="$(archive_root_for_parent "$ICLOUD_PARENT" "$ARCHIVE_FOLDER_NAME")"
EXTERNAL_ROOT="$(archive_root_for_parent "$EXTERNAL_PARENT" "$ARCHIVE_FOLDER_NAME")"
mkdir -p "$ICLOUD_ROOT" "$EXTERNAL_ROOT"

mkdir -p "$INSTALL_DIR"
{
  echo "# MacArchiveActions config"
  printf "export ICLOUD_ARCHIVE_ROOT=%q\n" "$ICLOUD_ROOT"
  printf "export EXTERNAL_ARCHIVE_ROOT=%q\n" "$EXTERNAL_ROOT"
} > "$CONFIG_FILE"

/usr/bin/osascript -e "display dialog \"已保存归档位置。\\n\\n归档文件夹：$ARCHIVE_FOLDER_NAME\\niCloud：$ICLOUD_ROOT\\n外置硬盘：$EXTERNAL_ROOT\" with title \"重新设置归档位置\" buttons {\"好\"} default button \"好\" with icon note"
