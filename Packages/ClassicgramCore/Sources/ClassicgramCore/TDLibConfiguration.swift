import Foundation
import TDLibSwift

public struct TDLibConfiguration: Equatable, Sendable {
    public var apiId: Int32
    public var apiHash: String
    public var databaseDirectory: URL
    public var databaseEncryptionKey: Data
    public var systemLanguageCode: String
    public var deviceModel: String
    public var systemVersion: String
    public var applicationVersion: String

    public init(
        apiId: Int32,
        apiHash: String,
        databaseDirectory: URL,
        databaseEncryptionKey: Data,
        systemLanguageCode: String,
        deviceModel: String,
        systemVersion: String,
        applicationVersion: String
    ) {
        self.apiId = apiId
        self.apiHash = apiHash
        self.databaseDirectory = databaseDirectory
        self.databaseEncryptionKey = databaseEncryptionKey
        self.systemLanguageCode = systemLanguageCode
        self.deviceModel = deviceModel
        self.systemVersion = systemVersion
        self.applicationVersion = applicationVersion
    }

    var tdlibParameters: SetTdlibParameters {
        SetTdlibParameters(
            useTestDc: false,
            databaseDirectory: databaseDirectory.path(percentEncoded: false),
            filesDirectory: databaseDirectory.appending(component: "files").path(percentEncoded: false),
            databaseEncryptionKey: databaseEncryptionKey,
            useFileDatabase: true,
            useChatInfoDatabase: true,
            useMessageDatabase: true,
            useSecretChats: true,
            apiId: apiId,
            apiHash: apiHash,
            systemLanguageCode: systemLanguageCode,
            deviceModel: deviceModel,
            systemVersion: systemVersion,
            applicationVersion: applicationVersion
        )
    }
}
