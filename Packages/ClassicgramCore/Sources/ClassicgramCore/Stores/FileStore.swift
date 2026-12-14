import Observation
import TDLibSwift

@MainActor
@Observable
public final class FileStore {
    private var filesByUniqueId: [String: File] = [:]
    @ObservationIgnored private let service: FileService

    init(service: FileService) {
        self.service = service
    }

    public func file(uniqueId: String) -> File? {
        filesByUniqueId[uniqueId]
    }

    public func localPath(uniqueId: String) -> String? {
        guard let file = filesByUniqueId[uniqueId] else { return nil }
        return Self.completedPath(file)
    }

    public func progress(uniqueId: String) -> Double? {
        guard let file = filesByUniqueId[uniqueId] else { return nil }
        if Self.completedPath(file) != nil {
            return 1
        }
        let total = max(file.size, file.expectedSize)
        guard total > 0 else { return nil }
        return min(1, Double(file.local.downloadedSize) / Double(total))
    }

    public func download(_ file: File, priority: Int32 = 1) async throws -> File {
        if Self.completedPath(file) != nil {
            remember(file)
            return file
        }
        if let cached = filesByUniqueId[file.remote.uniqueId], Self.completedPath(cached) != nil {
            return cached
        }
        let started = try await service.downloadFile(file.id, priority: priority)
        remember(started)
        return started
    }

    func apply(_ update: UpdateFile) {
        remember(update.file)
    }

    private func remember(_ file: File) {
        let uniqueId = file.remote.uniqueId
        guard !uniqueId.isEmpty else { return }
        filesByUniqueId[uniqueId] = file
    }

    private static func completedPath(_ file: File) -> String? {
        file.local.isDownloadingCompleted && !file.local.path.isEmpty ? file.local.path : nil
    }
}
