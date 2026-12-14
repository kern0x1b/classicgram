import Observation
import TDLibSwift

@MainActor
@Observable
public final class UserStore {
    private var usersById: [Int64: User] = [:]
    private var statusById: [Int64: UserStatus] = [:]
    private var fullInfoById: [Int64: UserFullInfo] = [:]
    @ObservationIgnored private let service: UserService

    init(service: UserService) {
        self.service = service
    }

    public func user(_ id: Int64) -> User? {
        usersById[id]
    }

    public func status(of id: Int64) -> UserStatus? {
        statusById[id]
    }

    public func fullInfo(_ id: Int64) -> UserFullInfo? {
        fullInfoById[id]
    }

    public func loadFullInfo(_ id: Int64) async throws -> UserFullInfo {
        if let cached = fullInfoById[id] {
            return cached
        }
        let info = try await service.fullInfo(id)
        fullInfoById[id] = info
        return info
    }

    func store(_ user: User) {
        usersById[user.id] = user
        statusById[user.id] = user.status
    }

    func apply(_ update: UpdateUser) {
        store(update.user)
    }

    func apply(_ update: UpdateUserStatus) {
        statusById[update.userId] = update.status
    }

    func apply(_ update: UpdateUserFullInfo) {
        fullInfoById[update.userId] = update.userFullInfo
    }
}
