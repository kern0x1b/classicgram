import Observation
import TDLibSwift

@MainActor
@Observable
public final class SupergroupStore {
    private var supergroupsById: [Int64: Supergroup] = [:]
    @ObservationIgnored private let service: ChatService

    init(service: ChatService) {
        self.service = service
    }

    public func supergroup(_ id: Int64) -> Supergroup? {
        supergroupsById[id]
    }

    public func load(_ id: Int64) async throws -> Supergroup {
        if let cached = supergroupsById[id] {
            return cached
        }
        let supergroup = try await service.supergroup(id)
        supergroupsById[id] = supergroup
        return supergroup
    }

    func apply(_ update: UpdateSupergroup) {
        supergroupsById[update.supergroup.id] = update.supergroup
    }
}
