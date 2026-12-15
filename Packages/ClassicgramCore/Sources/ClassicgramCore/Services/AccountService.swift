import TDLibSwift

public struct AccountService: Sendable {
    private let client: TDClient

    init(client: TDClient) {
        self.client = client
    }

    public func me() async throws -> User {
        try await client.send(GetMe())
    }

    public func phoneNumberInfo(for phoneNumber: String) async throws -> PhoneNumberInfo {
        try await client.send(GetPhoneNumberInfo(phoneNumberPrefix: phoneNumber))
    }

    public func logOut() async throws {
        _ = try await client.send(LogOut())
    }

    public func premiumState() async throws -> PremiumState {
        try await client.send(GetPremiumState())
    }
}
