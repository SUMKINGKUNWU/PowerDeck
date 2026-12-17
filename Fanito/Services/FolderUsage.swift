import Foundation

/// 只在弹层打开时扫描用户主目录的第一层文件夹；目录本身按遍历到的文件分配大小累计。
nonisolated enum FolderUsage {
    private static let keys: [URLResourceKey] = [
        .isDirectoryKey, .isSymbolicLinkKey, .isRegularFileKey,
        .fileAllocatedSizeKey, .totalFileAllocatedSizeKey, .fileSizeKey,
    ]

    static func scan(root: URL = FileManager.default.homeDirectoryForCurrentUser) -> [UsageItem]? {
        guard let children = try? FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: keys, options: []) else {
            return nil
        }
        var items: [UsageItem] = []
        for child in children {
            if Task.isCancelled { return nil }
            guard let values = try? child.resourceValues(forKeys: Set(keys)), values.isSymbolicLink != true else { continue }
            if values.isDirectory == true {
                var total: Int64 = 0
                if let enumerator = FileManager.default.enumerator(at: child, includingPropertiesForKeys: keys, options: [], errorHandler: { _, _ in true }) {
                    for case let url as URL in enumerator {
                        if Task.isCancelled { return nil }
                        guard let file = try? url.resourceValues(forKeys: Set(keys)), file.isRegularFile == true, file.isSymbolicLink != true else { continue }
                        total += Int64(file.totalFileAllocatedSize ?? file.fileAllocatedSize ?? file.fileSize ?? 0)
                    }
                }
                if total > 0 { items.append(UsageItem(name: child.lastPathComponent, value: Double(total), pid: nil)) }
            } else if values.isRegularFile == true {
                let total = Int64(values.totalFileAllocatedSize ?? values.fileAllocatedSize ?? values.fileSize ?? 0)
                if total > 0 { items.append(UsageItem(name: child.lastPathComponent, value: Double(total), pid: nil)) }
            }
        }
        return items
    }
}
