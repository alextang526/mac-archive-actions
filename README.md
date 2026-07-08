# Mac Archive Actions - Mac 文件归档助手

Finder Quick Actions for archiving selected files or folders to iCloud Drive or an external drive.

This is a small local utility. It is not a menu bar app, does not run a background sync service, and does not use a database. The Finder actions call a local Swift command-line tool through Automator workflows.

## Features

- Archive selected Finder files or folders to iCloud Drive.
- Archive selected Finder files or folders to an external drive.
- Supports multiple selected items.
- Creates monthly folders automatically, for example `2026-07`.
- Avoids overwriting existing names by appending numbers such as `file 2.pdf`.
- Shows native macOS confirmation and result dialogs.
- Writes JSON Lines logs to `~/Library/Logs/MacArchiveActions/archive.log`.
- For iCloud archives, it uses `FileManager.evictUbiquitousItem(at:)` to request removal of the local downloaded copy. It does not delete the iCloud file.

## Requirements

- macOS with Finder Quick Actions / Services.
- iCloud Drive enabled for the iCloud action.
- Swift toolchain or Xcode Command Line Tools for installation from source.

## Install

1. Download or clone this project.
2. Double-click `安装归档工具.command`.
3. Choose where the iCloud archive folder should be created. Choose a location inside iCloud Drive.
4. Choose where the external-drive archive folder should be created.
5. Enter an archive folder name. The default is `文件归档`.
6. The installer creates both archive folders, installs the tool, and creates the Finder Quick Actions.

If macOS blocks the `.command` file, right-click it and choose **Open**.

## Use

1. Open Finder.
2. Select one or more files or folders.
3. Right-click the selection.
4. Choose one of:
   - `Quick Actions` / `Services` -> `移入 iCloud 归档`
   - `Quick Actions` / `Services` -> `移入外置硬盘归档`

macOS may place Automator Quick Actions under `Quick Actions` or `Services` instead of the first-level right-click menu.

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

It checks whether the tool, workflows, iCloud Drive path, external archive folder, and log directory are available.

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

## Installed Files

```text
~/Library/Application Support/MacArchiveActions/
├── archive-tool
├── archive-to-icloud.sh
├── archive-to-external.sh
└── config.env

~/Library/Services/
├── 移入 iCloud 归档.workflow
└── 移入外置硬盘归档.workflow
```

## Safety Notes

- Failed moves do not delete the source item.
- External archive success is recorded only after the destination exists and the source path no longer exists.
- iCloud archiving never uses normal deletion to free local space.
- If local-copy eviction fails, the tool logs a warning and shows a message; the iCloud file is left intact.

## Project Layout

```text
mac-archive-actions/
├── Package.swift
├── README.md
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
    ├── reconfigure.sh
    └── uninstall.sh
```

## Manual Build

```sh
swift build -c release
```

The installer runs this automatically.

---

# Mac Archive Actions 中文说明

这是一个 Finder 右键归档工具，可以把选中的文件或文件夹移动到 iCloud Drive 或外置硬盘归档目录。

它是一个小型本地工具：没有菜单栏 App，没有后台同步服务，也没有数据库。Finder 快速操作通过 Automator workflow 调用本地 Swift 命令行工具。

## 功能

- 把 Finder 选中的文件或文件夹移入 iCloud 归档。
- 把 Finder 选中的文件或文件夹移入外置硬盘归档。
- 支持多选。
- 自动创建年月目录，例如 `2026-07`。
- 同名文件不会覆盖，会自动追加序号，例如 `file 2.pdf`。
- 执行前后使用 macOS 原生弹窗确认和提示。
- 日志写入 `~/Library/Logs/MacArchiveActions/archive.log`。
- iCloud 归档会用 `FileManager.evictUbiquitousItem(at:)` 尝试移除本机下载副本，不会删除 iCloud 文件。

## 系统要求

- 支持 Finder 快速操作 / 服务的 macOS。
- 使用 iCloud 归档前，需要启用 iCloud Drive。
- 从源码安装需要 Swift 工具链或 Xcode Command Line Tools。

## 安装

1. 下载或克隆这个项目。
2. 双击 `安装归档工具.command`。
3. 选择 iCloud 归档文件夹要放在哪里。这个位置必须在 iCloud Drive 里面。
4. 选择外置硬盘归档文件夹要放在哪里。
5. 输入归档文件夹名称，默认是 `文件归档`。
6. 安装脚本会创建两个归档文件夹，安装工具，并创建 Finder 快速操作。

如果 macOS 阻止打开 `.command` 文件，可以右键点击它，然后选择“打开”。

## 使用

1. 打开 Finder。
2. 选中一个或多个文件 / 文件夹。
3. 右键点击选中的项目。
4. 选择：
   - `快速操作` / `服务` -> `移入 iCloud 归档`
   - `快速操作` / `服务` -> `移入外置硬盘归档`

macOS 可能会把 Automator 快速操作放在 `快速操作` 或 `服务` 子菜单里，不一定显示在右键第一层。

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

它会检查工具、Finder 快速操作、iCloud Drive 路径、外置硬盘归档文件夹和日志目录是否可用。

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

## 安装后的文件

```text
~/Library/Application Support/MacArchiveActions/
├── archive-tool
├── archive-to-icloud.sh
├── archive-to-external.sh
└── config.env

~/Library/Services/
├── 移入 iCloud 归档.workflow
└── 移入外置硬盘归档.workflow
```

## 安全说明

- 移动失败时不会删除源文件。
- 外置硬盘归档只有在确认目标存在、源路径不存在后，才记录为成功。
- iCloud 归档不会用普通删除来释放本机空间。
- 如果移除本机下载副本失败，工具只会记录日志并提示用户，不会删除 iCloud 云端文件。

## 项目结构

```text
mac-archive-actions/
├── Package.swift
├── README.md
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
    ├── reconfigure.sh
    └── uninstall.sh
```

## 手动编译

```sh
swift build -c release
```

安装脚本会自动执行这一步。
