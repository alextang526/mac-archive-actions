# Mac Archive Actions - Mac 文件归档助手

这是一个 Finder 右键归档工具，可以把选中的文件或文件夹移动到 iCloud Drive 或外置硬盘里的归档文件夹。

它是一个小型本地工具：没有菜单栏 App，没有后台服务，也没有数据库。

## 推荐安装方式

普通用户建议下载发布包：

1. 从 GitHub Releases 下载 `MacArchiveActions-vX.X.X.zip`。
2. 解压。
3. 双击 `安装归档工具.command`。
4. 选择 iCloud 归档文件夹要放在哪里。这个位置必须在 iCloud Drive 里面。
5. 选择外置硬盘归档文件夹要放在哪里。
6. 输入归档文件夹名称，默认是 `文件归档`。

发布包已经带有预编译的 `archive-tool`，所以不需要安装 Swift，也不需要安装 Xcode Command Line Tools。当前预编译包适用于 Apple Silicon Mac（`arm64`）。Intel Mac 用户可以从源码安装。

如果 macOS 阻止打开 `.command` 文件，可以右键点击它，然后选择“打开”。

## 使用方法

1. 打开 Finder。
2. 选中一个或多个文件 / 文件夹。
3. 右键点击选中的项目。
4. 在 `快速操作` 或 `服务` 里选择：
   - `移入 iCloud 归档`
   - `移入外置硬盘归档`

macOS 会自己决定 Automator 快速操作显示在哪里，所以它们可能在 `快速操作` 或 `服务` 子菜单里，不一定显示在右键第一层。

## 功能

- 把 Finder 选中的文件或文件夹移入 iCloud 归档。
- 把 Finder 选中的文件或文件夹移入外置硬盘归档。
- 支持多选。
- 自动创建年月目录，例如 `2026-07`。
- 同名文件不会覆盖，会自动追加序号，例如 `file 2.pdf`。
- 执行前后使用 macOS 原生弹窗确认和提示。
- 日志写入 `~/Library/Logs/MacArchiveActions/archive.log`。
- iCloud 归档会用 `FileManager.evictUbiquitousItem(at:)` 尝试移除本机下载副本。

## 重新设置归档位置

双击：

```text
重新设置归档位置.command
```

它会更新：

```text
~/Library/Application Support/MacArchiveActions/config.env
```

它不会移动已经归档的文件。

## 检查安装

双击：

```text
检查归档工具安装.command
```

它会检查工具、Finder 快速操作、归档文件夹和日志目录是否可用。

## 卸载

双击：

```text
卸载归档工具.command
```

它会删除：

```text
~/Library/Application Support/MacArchiveActions/
~/Library/Services/移入 iCloud 归档.workflow
~/Library/Services/移入外置硬盘归档.workflow
```

它不会删除已经归档的文件，也不会删除日志。

## 安全说明

- 移动失败时不会删除源文件。
- 外置硬盘归档只有在确认目标存在、源路径不存在后，才记录为成功。
- iCloud 归档不会用普通删除来释放本机空间。
- 如果移除 iCloud 本机下载副本失败，工具只会记录日志，不会删除 iCloud 云端文件。

## 从源码安装

从源码安装需要 Swift 或 Xcode Command Line Tools，因为源码仓库不包含 `bin/archive-tool`。

```sh
git clone https://github.com/alextang526/mac-archive-actions.git
cd mac-archive-actions
./安装归档工具.command
```

## 构建发布包

维护者可以用下面的命令生成发布 zip：

```sh
./scripts/package-release.sh
```

生成的 zip 会包含 `bin/archive-tool`，普通用户安装时不需要 Swift。

## 项目结构

```text
mac-archive-actions/
├── Package.swift
├── README.md
├── VERSION
├── 安装归档工具.command
├── 卸载归档工具.command
├── 重新设置归档位置.command
├── 检查归档工具安装.command
├── Sources/
│   └── ArchiveTool/
│       └── main.swift
└── scripts/
    ├── archive-to-external.sh
    ├── archive-to-icloud.sh
    ├── check-install.sh
    ├── install.sh
    ├── package-release.sh
    ├── reconfigure.sh
    └── uninstall.sh
```

---

# English

Finder Quick Actions for moving selected files or folders into an iCloud Drive archive folder or an external-drive archive folder.

This is a small local utility. It is not a menu bar app, does not run a background service, and does not use a database.

## Recommended Install

For most users, use the release package:

1. Download `MacArchiveActions-vX.X.X.zip` from GitHub Releases.
2. Unzip it.
3. Double-click `安装归档工具.command`.
4. Choose where to create the iCloud archive folder. This must be inside iCloud Drive.
5. Choose where to create the external-drive archive folder.
6. Enter the archive folder name. The default is `文件归档`.

The release package includes a prebuilt `archive-tool`, so you do not need to install Swift or Xcode Command Line Tools. The current prebuilt package is for Apple Silicon Macs (`arm64`). Intel Mac users can install from source.

If macOS blocks the `.command` file, right-click it and choose **Open**.

## Use

1. Open Finder.
2. Select one or more files or folders.
3. Right-click the selection.
4. Choose one of these actions under `Quick Actions` or `Services`:
   - `移入 iCloud 归档`
   - `移入外置硬盘归档`

macOS decides where Automator Quick Actions appear. They may be under `Quick Actions` or `Services`, not always in the first-level right-click menu.

## Features

- Archives selected Finder files or folders to iCloud Drive.
- Archives selected Finder files or folders to an external drive.
- Supports multiple selected items.
- Creates monthly folders automatically, for example `2026-07`.
- Avoids overwriting existing names by appending numbers, such as `file 2.pdf`.
- Shows native macOS confirmation and result dialogs.
- Writes logs to `~/Library/Logs/MacArchiveActions/archive.log`.
- For iCloud archives, requests local-copy eviction with `FileManager.evictUbiquitousItem(at:)`.

## Change Archive Locations

Double-click:

```text
重新设置归档位置.command
```

This updates:

```text
~/Library/Application Support/MacArchiveActions/config.env
```

It does not move existing archived files.

## Check Installation

Double-click:

```text
检查归档工具安装.command
```

It checks the installed tool, Finder Quick Actions, archive folders, and log directory.

## Uninstall

Double-click:

```text
卸载归档工具.command
```

It removes:

```text
~/Library/Application Support/MacArchiveActions/
~/Library/Services/移入 iCloud 归档.workflow
~/Library/Services/移入外置硬盘归档.workflow
```

It does not delete archived files or logs.

## Safety Notes

- Failed moves do not delete the source item.
- External-drive archive success is recorded only after the destination exists and the source path no longer exists.
- iCloud archiving never uses normal delete to free local space.
- If iCloud local-copy eviction fails, the tool logs a warning and leaves the iCloud file intact.

## Source Install

Installing from source requires Swift or Xcode Command Line Tools, because the source tree does not include `bin/archive-tool`.

```sh
git clone https://github.com/alextang526/mac-archive-actions.git
cd mac-archive-actions
./安装归档工具.command
```

## Build Release Package

Maintainers can build a release zip with:

```sh
./scripts/package-release.sh
```

The generated zip includes `bin/archive-tool` and can be installed without Swift.
