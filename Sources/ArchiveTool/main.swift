import Foundation

enum ArchiveAction: String {
    case iCloud = "icloud"
    case external = "external"

    var displayName: String {
        switch self {
        case .iCloud:
            return "移入 iCloud 归档"
        case .external:
            return "移入外置硬盘归档"
        }
    }
}

enum ArchiveToolError: Error, CustomStringConvertible {
    case usage
    case noInput
    case invalidAction(String)
    case externalArchiveRootMissing
    case externalVolumeMissing(URL)
    case targetNotWritable(URL)
    case sourceMissing(URL)
    case verificationFailed(String)

    var description: String {
        switch self {
        case .usage:
            return "Usage: archive-tool <icloud|external> <file-or-folder> [...]"
        case .noInput:
            return "没有收到 Finder 传入的文件或文件夹。"
        case .invalidAction(let action):
            return "未知动作：\(action)。"
        case .externalArchiveRootMissing:
            return "未设置外置硬盘归档文件夹。请先运行安装或重新设置归档位置。"
        case .externalVolumeMissing(let url):
            return "外置硬盘归档文件夹未插入或不可访问：\(url.path)。"
        case .targetNotWritable(let url):
            return "目标目录不可写：\(url.path)。"
        case .sourceMissing(let url):
            return "源文件不存在：\(url.path)。"
        case .verificationFailed(let message):
            return message
        }
    }
}

struct MoveSummary {
    var moved = 0
    var failed = 0
    var evictionWarnings = 0
}

final class ArchiveLogger {
    private let fileManager = FileManager.default
    private let logURL: URL
    private let isoFormatter = ISO8601DateFormatter()

    init() throws {
        let logsDirectory = fileManager.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Logs/MacArchiveActions", isDirectory: true)
        try fileManager.createDirectory(at: logsDirectory, withIntermediateDirectories: true)
        logURL = logsDirectory.appendingPathComponent("archive.log", isDirectory: false)
        if !fileManager.fileExists(atPath: logURL.path) {
            fileManager.createFile(atPath: logURL.path, contents: nil)
        }
    }

    func record(
        action: ArchiveAction,
        source: URL?,
        destination: URL?,
        result: String,
        error: String? = nil
    ) {
        let record: [String: Any] = [
            "time": isoFormatter.string(from: Date()),
            "action": action.rawValue,
            "source": source?.path ?? "",
            "destination": destination?.path ?? "",
            "result": result,
            "error": error ?? ""
        ]

        do {
            var data = try JSONSerialization.data(withJSONObject: record, options: [.sortedKeys])
            data.append(0x0A)
            let handle = try FileHandle(forWritingTo: logURL)
            try handle.seekToEnd()
            try handle.write(contentsOf: data)
            try handle.close()
        } catch {
            fputs("Failed to write log: \(error)\n", stderr)
        }
    }
}

func yearMonthFolderName(for date: Date = Date()) -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.dateFormat = "yyyy-MM"
    return formatter.string(from: date)
}

func expandedFileURL(_ path: String) -> URL {
    let expanded = NSString(string: path).expandingTildeInPath
    return URL(fileURLWithPath: expanded).standardizedFileURL
}

func iCloudArchiveRoot() -> URL {
    let environment = ProcessInfo.processInfo.environment
    if let override = environment["ICLOUD_ARCHIVE_ROOT"], !override.isEmpty {
        return expandedFileURL(override)
    }

    return FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Mobile Documents/com~apple~CloudDocs/文件归档", isDirectory: true)
}

func externalArchiveRoot() throws -> URL {
    let environment = ProcessInfo.processInfo.environment

    if let override = environment["EXTERNAL_ARCHIVE_ROOT"], !override.isEmpty {
        let rootURL = expandedFileURL(override)
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: rootURL.path, isDirectory: &isDirectory),
              isDirectory.boolValue else {
            throw ArchiveToolError.externalVolumeMissing(rootURL)
        }
        return rootURL
    }

    throw ArchiveToolError.externalArchiveRootMissing
}

func archiveDirectory(for action: ArchiveAction) throws -> URL {
    let root: URL
    switch action {
    case .iCloud:
        root = iCloudArchiveRoot()
    case .external:
        root = try externalArchiveRoot()
    }

    return root.appendingPathComponent(yearMonthFolderName(), isDirectory: true)
}

func ensureWritableDirectory(_ url: URL) throws {
    let fileManager = FileManager.default
    try fileManager.createDirectory(at: url, withIntermediateDirectories: true)

    guard fileManager.isWritableFile(atPath: url.path) else {
        throw ArchiveToolError.targetNotWritable(url)
    }
}

func uniqueDestinationURL(for sourceURL: URL, in directoryURL: URL) -> URL {
    let fileManager = FileManager.default
    let fileName = sourceURL.lastPathComponent
    let fileExtension = sourceURL.pathExtension
    let baseName: String

    if fileExtension.isEmpty {
        baseName = fileName
    } else {
        baseName = sourceURL.deletingPathExtension().lastPathComponent
    }

    var candidate = directoryURL.appendingPathComponent(fileName)
    var index = 2

    while fileManager.fileExists(atPath: candidate.path) {
        let nextName: String
        if fileExtension.isEmpty {
            nextName = "\(baseName) \(index)"
        } else {
            nextName = "\(baseName) \(index).\(fileExtension)"
        }

        candidate = directoryURL.appendingPathComponent(nextName)
        index += 1
    }

    return candidate
}

func appleScriptLiteral(_ value: String) -> String {
    func escapedLine(_ line: String) -> String {
        line
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
    }

    return value
        .components(separatedBy: "\n")
        .map { "\"\(escapedLine($0))\"" }
        .joined(separator: " & return & ")
}

@discardableResult
func runAppleScript(_ script: String) -> Int32 {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
    process.arguments = ["-e", script]

    do {
        try process.run()
        process.waitUntilExit()
        return process.terminationStatus
    } catch {
        fputs("Failed to run osascript: \(error)\n", stderr)
        return 1
    }
}

func confirm(action: ArchiveAction, count: Int, targetDirectory: URL) -> Bool {
    let message: String
    switch action {
    case .iCloud:
        message = """
        将移动到 iCloud 归档目录，完成后会尝试释放本机空间。

        项目数：\(count)
        目标目录：\(targetDirectory.path)

        是否继续？
        """
    case .external:
        message = """
        将移动到外置硬盘归档目录，原位置文件会被移走。

        项目数：\(count)
        目标目录：\(targetDirectory.path)

        是否继续？
        """
    }

    let script = """
    display dialog \(appleScriptLiteral(message)) with title \(appleScriptLiteral(action.displayName)) buttons {"取消", "继续"} default button "继续" cancel button "取消" with icon caution
    """
    return runAppleScript(script) == 0
}

func showDialog(title: String, message: String, critical: Bool = false) {
    let icon = critical ? "stop" : "note"
    let script = """
    display dialog \(appleScriptLiteral(message)) with title \(appleScriptLiteral(title)) buttons {"好"} default button "好" with icon \(icon)
    """
    _ = runAppleScript(script)
}

func logBulkFailure(
    logger: ArchiveLogger,
    action: ArchiveAction,
    sourceURLs: [URL],
    destinationDirectory: URL?,
    error: Error
) {
    for sourceURL in sourceURLs {
        logger.record(
            action: action,
            source: sourceURL,
            destination: destinationDirectory,
            result: "failed",
            error: String(describing: error)
        )
    }
}

func moveItems(
    action: ArchiveAction,
    sourceURLs: [URL],
    targetDirectory: URL,
    logger: ArchiveLogger
) -> MoveSummary {
    let fileManager = FileManager.default
    var summary = MoveSummary()

    for sourceURL in sourceURLs {
        guard fileManager.fileExists(atPath: sourceURL.path) else {
            summary.failed += 1
            logger.record(
                action: action,
                source: sourceURL,
                destination: nil,
                result: "failed",
                error: ArchiveToolError.sourceMissing(sourceURL).description
            )
            continue
        }

        let destinationURL = uniqueDestinationURL(for: sourceURL, in: targetDirectory)

        do {
            try fileManager.moveItem(at: sourceURL, to: destinationURL)

            let destinationExists = fileManager.fileExists(atPath: destinationURL.path)
            let sourceStillExists = fileManager.fileExists(atPath: sourceURL.path)

            guard destinationExists else {
                throw ArchiveToolError.verificationFailed("移动后无法确认目标文件存在：\(destinationURL.path)。")
            }

            guard !sourceStillExists else {
                throw ArchiveToolError.verificationFailed("移动后源路径仍然存在：\(sourceURL.path)。")
            }

            var warning: String?
            if action == .iCloud {
                do {
                    try fileManager.evictUbiquitousItem(at: destinationURL)
                } catch {
                    warning = "已移动，但无法确认本机副本已释放：\(error)"
                    summary.evictionWarnings += 1
                }
            }

            summary.moved += 1
            logger.record(
                action: action,
                source: sourceURL,
                destination: destinationURL,
                result: warning == nil ? "success" : "success_with_warning",
                error: warning
            )
        } catch {
            summary.failed += 1
            logger.record(
                action: action,
                source: sourceURL,
                destination: destinationURL,
                result: "failed",
                error: String(describing: error)
            )
        }
    }

    return summary
}

func parseArguments() throws -> (ArchiveAction, [URL]) {
    let arguments = Array(CommandLine.arguments.dropFirst())
    guard let actionName = arguments.first else {
        throw ArchiveToolError.usage
    }

    guard let action = ArchiveAction(rawValue: actionName) else {
        throw ArchiveToolError.invalidAction(actionName)
    }

    let paths = Array(arguments.dropFirst())
    guard !paths.isEmpty else {
        throw ArchiveToolError.noInput
    }

    return (action, paths.map(expandedFileURL))
}

func main() -> Int32 {
    let logger: ArchiveLogger
    do {
        logger = try ArchiveLogger()
    } catch {
        showDialog(
            title: "归档工具错误",
            message: "无法创建日志文件：\(error)",
            critical: true
        )
        return 1
    }

    let action: ArchiveAction
    let sourceURLs: [URL]
    do {
        (action, sourceURLs) = try parseArguments()
    } catch {
        showDialog(
            title: "归档工具错误",
            message: String(describing: error),
            critical: true
        )
        return 2
    }

    let targetDirectory: URL
    do {
        targetDirectory = try archiveDirectory(for: action)
    } catch {
        logBulkFailure(logger: logger, action: action, sourceURLs: sourceURLs, destinationDirectory: nil, error: error)
        showDialog(
            title: action.displayName,
            message: "\(error)\n\n没有移动任何文件。请查看日志：~/Library/Logs/MacArchiveActions/archive.log",
            critical: true
        )
        return 1
    }

    guard confirm(action: action, count: sourceURLs.count, targetDirectory: targetDirectory) else {
        for sourceURL in sourceURLs {
            logger.record(
                action: action,
                source: sourceURL,
                destination: targetDirectory,
                result: "cancelled",
                error: "用户取消操作。"
            )
        }
        return 0
    }

    do {
        try ensureWritableDirectory(targetDirectory)
    } catch {
        logBulkFailure(logger: logger, action: action, sourceURLs: sourceURLs, destinationDirectory: targetDirectory, error: error)
        showDialog(
            title: action.displayName,
            message: "\(error)\n\n没有移动任何文件。请查看日志：~/Library/Logs/MacArchiveActions/archive.log",
            critical: true
        )
        return 1
    }

    let summary = moveItems(
        action: action,
        sourceURLs: sourceURLs,
        targetDirectory: targetDirectory,
        logger: logger
    )

    if summary.failed == 0 {
        var message = "已移动 \(summary.moved) 个项目。"
        if action == .iCloud, summary.evictionWarnings > 0 {
            message += "\n\n其中 \(summary.evictionWarnings) 个项目无法确认已释放本机副本；没有删除 iCloud 云端文件。请查看日志。"
        }
        showDialog(title: action.displayName, message: message)
        return 0
    } else {
        showDialog(
            title: action.displayName,
            message: "已移动 \(summary.moved) 个项目，失败 \(summary.failed) 个项目。\n\n请查看日志：~/Library/Logs/MacArchiveActions/archive.log",
            critical: true
        )
        return 1
    }
}

exit(main())
