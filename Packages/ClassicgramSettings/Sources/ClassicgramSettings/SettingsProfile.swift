import TDLibSwift

public struct SettingsProfile: Equatable, Sendable {
    public let id: Int64
    public let firstName: String
    public let lastName: String
    public let username: String?
    public let phoneNumber: String
    public let photoUniqueId: String?

    public init(_ user: User) {
        id = user.id
        firstName = user.firstName
        lastName = user.lastName
        username = user.usernames?.activeUsernames.first
        phoneNumber = user.phoneNumber
        photoUniqueId = user.profilePhoto?.small.remote.uniqueId
    }

    public var fullName: String {
        [firstName, lastName].filter { !$0.isEmpty }.joined(separator: " ")
    }
}
