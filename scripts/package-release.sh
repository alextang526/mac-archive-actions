#!/bin/zsh
set -euo pipefail

PROJECT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
VERSION="$(tr -d '[:space:]' < "$PROJECT_DIR/VERSION")"
PACKAGE_NAME="MacArchiveActions-v$VERSION"
OUTPUT_DIR="${1:-$PROJECT_DIR}"
STAGE_ROOT="$PROJECT_DIR/.release"
STAGE_DIR="$STAGE_ROOT/$PACKAGE_NAME"
ZIP_PATH="$OUTPUT_DIR/$PACKAGE_NAME.zip"

mkdir -p "$OUTPUT_DIR"
rm -rf "$STAGE_ROOT"
mkdir -p "$STAGE_DIR/bin" "$STAGE_DIR/Sources" "$STAGE_DIR/scripts"

cd "$PROJECT_DIR"
CLANG_MODULE_CACHE_PATH="$PROJECT_DIR/.build/clang-module-cache" swift build -c release --cache-path "$PROJECT_DIR/.build/swiftpm-cache"

cp "$PROJECT_DIR/.build/release/archive-tool" "$STAGE_DIR/bin/archive-tool"
cp "$PROJECT_DIR/Package.swift" "$STAGE_DIR/"
cp "$PROJECT_DIR/README.md" "$STAGE_DIR/"
cp "$PROJECT_DIR/LICENSE" "$STAGE_DIR/"
cp "$PROJECT_DIR/VERSION" "$STAGE_DIR/"
cp "$PROJECT_DIR/安装归档工具.command" "$STAGE_DIR/"
cp "$PROJECT_DIR/卸载归档工具.command" "$STAGE_DIR/"
cp "$PROJECT_DIR/重新设置归档位置.command" "$STAGE_DIR/"
cp "$PROJECT_DIR/检查归档工具安装.command" "$STAGE_DIR/"
cp -R "$PROJECT_DIR/Sources/ArchiveTool" "$STAGE_DIR/Sources/"
cp "$PROJECT_DIR/scripts/archive-to-external.sh" "$STAGE_DIR/scripts/"
cp "$PROJECT_DIR/scripts/archive-to-icloud.sh" "$STAGE_DIR/scripts/"
cp "$PROJECT_DIR/scripts/check-install.sh" "$STAGE_DIR/scripts/"
cp "$PROJECT_DIR/scripts/install.sh" "$STAGE_DIR/scripts/"
cp "$PROJECT_DIR/scripts/reconfigure.sh" "$STAGE_DIR/scripts/"
cp "$PROJECT_DIR/scripts/uninstall.sh" "$STAGE_DIR/scripts/"

chmod +x "$STAGE_DIR/bin/archive-tool"
chmod +x "$STAGE_DIR/"*.command
chmod +x "$STAGE_DIR/scripts/"*.sh

rm -f "$ZIP_PATH"
ditto -c -k --norsrc --keepParent "$STAGE_DIR" "$ZIP_PATH"

printf "%s\n" "$ZIP_PATH"
