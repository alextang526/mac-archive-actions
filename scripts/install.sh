#!/bin/zsh
set -euo pipefail

APP_NAME="MacArchiveActions"
PROJECT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
INSTALL_DIR="$HOME/Library/Application Support/$APP_NAME"
CONFIG_FILE="$INSTALL_DIR/config.env"
SERVICES_DIR="$HOME/Library/Services"
ICLOUD_DRIVE_ROOT="$HOME/Library/Mobile Documents/com~apple~CloudDocs"

dialog() {
  /usr/bin/osascript -e "display dialog \"$1\" with title \"$2\" buttons {\"好\"} default button \"好\" with icon $3"
}

prompt_icloud_parent() {
  /usr/bin/osascript <<APPLESCRIPT
set defaultFolder to POSIX file "$ICLOUD_DRIVE_ROOT"
set chosenFolder to choose folder with prompt "请选择 iCloud Drive 里的位置，用来放 iCloud 归档文件夹。" default location defaultFolder
POSIX path of chosenFolder
APPLESCRIPT
}

prompt_external_parent() {
  /usr/bin/osascript <<APPLESCRIPT
set chosenFolder to choose folder with prompt "请选择外置硬盘上归档文件夹要放在哪里。工具会在这里创建归档文件夹。"
POSIX path of chosenFolder
APPLESCRIPT
}

prompt_archive_folder_name() {
  /usr/bin/osascript <<APPLESCRIPT
set answer to display dialog "归档文件夹叫什么名字？" default answer "文件归档" with title "安装归档工具" buttons {"取消", "继续"} default button "继续" cancel button "取消"
text returned of answer
APPLESCRIPT
}

shell_quote() {
  printf "%q" "$1"
}

xml_escape() {
  printf "%s" "$1" | /usr/bin/perl -pe 's/&/&amp;/g; s/</&lt;/g; s/>/&gt;/g; s/"/&quot;/g;'
}

write_config() {
  local icloud_root="$1"
  local external_root="$2"
  mkdir -p "$INSTALL_DIR"
  {
    echo "# MacArchiveActions config"
    echo "export ICLOUD_ARCHIVE_ROOT=$(shell_quote "$icloud_root")"
    echo "export EXTERNAL_ARCHIVE_ROOT=$(shell_quote "$external_root")"
  } > "$CONFIG_FILE"
}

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

is_under_directory() {
  local child="${1%/}"
  local parent="${2%/}"
  [[ "$child" == "$parent" || "$child" == "$parent/"* ]]
}

build_tool() {
  if [[ -x "$PROJECT_DIR/bin/archive-tool" ]]; then
    return
  fi

  if ! command -v swift >/dev/null 2>&1; then
    dialog "没有找到 Swift，也没有找到下载包自带的 bin/archive-tool。\n\n如果你是普通用户，请从 GitHub Releases 下载 zip 安装包。\n如果你是从源码安装，请先安装 Xcode Command Line Tools。" "安装归档工具" "stop"
    exit 1
  fi

  cd "$PROJECT_DIR"
  CLANG_MODULE_CACHE_PATH="$PROJECT_DIR/.build/clang-module-cache" swift build -c release --cache-path "$PROJECT_DIR/.build/swiftpm-cache"
}

copy_files() {
  local tool_path="$PROJECT_DIR/bin/archive-tool"
  if [[ ! -x "$tool_path" ]]; then
    tool_path="$PROJECT_DIR/.build/release/archive-tool"
  fi
  if [[ ! -x "$tool_path" ]]; then
    dialog "安装失败：找不到 archive-tool 可执行文件。" "安装归档工具" "stop"
    exit 1
  fi

  mkdir -p "$INSTALL_DIR"
  cp "$tool_path" "$INSTALL_DIR/archive-tool"
  cp "$PROJECT_DIR/scripts/archive-to-icloud.sh" "$INSTALL_DIR/archive-to-icloud.sh"
  cp "$PROJECT_DIR/scripts/archive-to-external.sh" "$INSTALL_DIR/archive-to-external.sh"
  chmod +x "$INSTALL_DIR/archive-tool" "$INSTALL_DIR/archive-to-icloud.sh" "$INSTALL_DIR/archive-to-external.sh"
}

write_workflow() {
  local service_name="$1"
  local wrapper_path="$2"
  local bundle_suffix="$3"
  local workflow_dir="$SERVICES_DIR/$service_name.workflow"
  local contents_dir="$workflow_dir/Contents"
  local command_string="\"$wrapper_path\" \"\$@\" >/dev/null 2>&1 &!"
  local escaped_command

  escaped_command="$(xml_escape "$command_string")"

  rm -rf "$workflow_dir"
  mkdir -p "$contents_dir"

  cat > "$contents_dir/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleIdentifier</key>
  <string>local.macarchiveactions.$bundle_suffix</string>
  <key>CFBundleName</key>
  <string>$service_name</string>
  <key>CFBundlePackageType</key>
  <string>BNDL</string>
  <key>NSServices</key>
  <array>
    <dict>
      <key>NSMenuItem</key>
      <dict>
        <key>default</key>
        <string>$service_name</string>
      </dict>
      <key>NSMessage</key>
      <string>runWorkflowAsService</string>
      <key>NSRequiredContext</key>
      <dict>
        <key>NSTextContent</key>
        <string>FilePath</string>
      </dict>
      <key>NSSendFileTypes</key>
      <array>
        <string>public.item</string>
        <string>public.folder</string>
        <string>public.directory</string>
      </array>
    </dict>
  </array>
</dict>
</plist>
EOF

  cat > "$contents_dir/document.wflow" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>AMApplicationBuild</key>
  <string>521</string>
  <key>AMApplicationVersion</key>
  <string>2.10</string>
  <key>AMDocumentVersion</key>
  <string>2</string>
  <key>actions</key>
  <array>
    <dict>
      <key>action</key>
      <dict>
        <key>ActionBundlePath</key>
        <string>/System/Library/Automator/Run Shell Script.action</string>
        <key>ActionName</key>
        <string>Run Shell Script</string>
        <key>ActionParameters</key>
        <dict>
          <key>COMMAND_STRING</key>
          <string>$escaped_command</string>
          <key>CheckedForUserDefaultShell</key>
          <true/>
          <key>inputMethod</key>
          <integer>1</integer>
          <key>shell</key>
          <string>/bin/zsh</string>
          <key>source</key>
          <string></string>
        </dict>
        <key>BundleIdentifier</key>
        <string>com.apple.RunShellScript</string>
      </dict>
      <key>isViewVisible</key>
      <true/>
    </dict>
  </array>
  <key>connectors</key>
  <dict/>
  <key>workflowMetaData</key>
  <dict>
    <key>serviceApplicationBundleIdentifier</key>
    <string>com.apple.finder</string>
    <key>serviceApplicationPath</key>
    <string>/System/Library/CoreServices/Finder.app</string>
    <key>serviceInputTypeIdentifier</key>
    <string>com.apple.Automator.fileSystemObject</string>
    <key>serviceOutputTypeIdentifier</key>
    <string>com.apple.Automator.nothing</string>
    <key>workflowTypeIdentifier</key>
    <string>com.apple.Automator.servicesMenu</string>
  </dict>
</dict>
</plist>
EOF
}

main() {
  local icloud_parent
  local external_parent
  local icloud_root
  local external_root
  local archive_folder_name

  if [[ -n "${MAC_ARCHIVE_ICLOUD_PARENT:-}" ]]; then
    icloud_parent="$MAC_ARCHIVE_ICLOUD_PARENT"
  else
    icloud_parent="$(prompt_icloud_parent)"
  fi
  if [[ -z "$icloud_parent" || "$icloud_parent" == *"\""* || "$icloud_parent" == *$'\n'* ]]; then
    dialog "iCloud 归档父目录不能为空，也不能包含英文双引号或换行。" "安装归档工具" "stop"
    exit 1
  fi
  if [[ ! -d "$icloud_parent" ]]; then
    dialog "找不到这个 iCloud 归档父目录：$icloud_parent" "安装归档工具" "stop"
    exit 1
  fi
  if ! is_under_directory "$icloud_parent" "$ICLOUD_DRIVE_ROOT"; then
    dialog "iCloud 归档位置必须选择在 iCloud Drive 里面。\n\n请重新安装，并选择：$ICLOUD_DRIVE_ROOT 或它下面的文件夹。" "安装归档工具" "stop"
    exit 1
  fi

  if [[ -n "${MAC_ARCHIVE_EXTERNAL_PARENT:-}" ]]; then
    external_parent="$MAC_ARCHIVE_EXTERNAL_PARENT"
  elif [[ -n "${MAC_ARCHIVE_EXTERNAL_ROOT:-}" ]]; then
    external_parent="$MAC_ARCHIVE_EXTERNAL_ROOT"
  else
    external_parent="$(prompt_external_parent)"
  fi
  if [[ -z "$external_parent" || "$external_parent" == *"\""* || "$external_parent" == *$'\n'* ]]; then
    dialog "外置硬盘归档父目录不能为空，也不能包含英文双引号或换行。" "安装归档工具" "stop"
    exit 1
  fi
  if [[ ! -d "$external_parent" ]]; then
    dialog "找不到这个外置硬盘归档父目录：$external_parent" "安装归档工具" "stop"
    exit 1
  fi

  if [[ -n "${MAC_ARCHIVE_FOLDER_NAME:-}" ]]; then
    archive_folder_name="$MAC_ARCHIVE_FOLDER_NAME"
  else
    archive_folder_name="$(prompt_archive_folder_name)"
  fi
  if [[ -z "$archive_folder_name" || "$archive_folder_name" == *"/"* || "$archive_folder_name" == *":"* || "$archive_folder_name" == *"\""* || "$archive_folder_name" == *$'\n'* ]]; then
    dialog "归档文件夹名称不能为空，也不能包含 /、:、英文双引号或换行。" "安装归档工具" "stop"
    exit 1
  fi

  icloud_root="$(archive_root_for_parent "$icloud_parent" "$archive_folder_name")"
  external_root="$(archive_root_for_parent "$external_parent" "$archive_folder_name")"
  mkdir -p "$icloud_root" "$external_root"

  build_tool
  write_config "$icloud_root" "$external_root"
  copy_files

  mkdir -p "$SERVICES_DIR"
  write_workflow "移入 iCloud 归档" "$INSTALL_DIR/archive-to-icloud.sh" "icloud"
  write_workflow "移入外置硬盘归档" "$INSTALL_DIR/archive-to-external.sh" "external"

  /usr/bin/plutil -lint "$SERVICES_DIR/移入 iCloud 归档.workflow/Contents/Info.plist" >/dev/null
  /usr/bin/plutil -lint "$SERVICES_DIR/移入 iCloud 归档.workflow/Contents/document.wflow" >/dev/null
  /usr/bin/plutil -lint "$SERVICES_DIR/移入外置硬盘归档.workflow/Contents/Info.plist" >/dev/null
  /usr/bin/plutil -lint "$SERVICES_DIR/移入外置硬盘归档.workflow/Contents/document.wflow" >/dev/null

  if [[ -z "${MAC_ARCHIVE_SKIP_DIALOGS:-}" ]]; then
    dialog "安装完成。\n\n怎么使用：\n1. 打开 Finder。\n2. 选中文件或文件夹。\n3. 右键点击。\n4. 在“快速操作”或“服务”里选择：移入 iCloud 归档 / 移入外置硬盘归档。\n\n归档文件夹：$archive_folder_name\niCloud 归档：$icloud_root\n外置硬盘归档：$external_root" "安装归档工具" "note"
  fi
}

main "$@"
