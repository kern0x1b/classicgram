import TDLibSwift

public struct SettingsProfile: Equatable, Sendable {
    public let id: Int64
    public let firstName: String
    public let lastName: String
    public let username: String?
    public let phoneNumber: String
    public let photoUniqueId: String?

    public init(
        id: Int64,
        firstName: String,
        lastName: String,
        username: String?,
        phoneNumber: String,
        photoUniqueId: String?
    ) {
        self.id = id
        self.firstName = firstName
        self.lastName = lastName
        self.username = username
        self.phoneNumber = phoneNumber
        self.photoUniqueId = photoUniqueId
    }

    public init(_ user: User) {
        self.init(
            id: user.id,
            firstName: user.firstName,
            lastName: user.lastName,
            username: user.usernames?.activeUsernames.first,
            phoneNumber: user.phoneNumber,
            photoUniqueId: user.profilePhoto?.small.remote.uniqueId
        )
    }

    public var fullName: String {
        [firstName, lastName].filter { !$0.isEmpty }.joined(separator: " ")
    }
}
