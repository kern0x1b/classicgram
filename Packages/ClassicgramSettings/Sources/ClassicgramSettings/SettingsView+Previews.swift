import SwiftUI
import TDLibSwift

#Preview("Loaded") {
    SettingsView(model: SettingsModel(client: FakeSettingsClient(me: .value(SettingsFixtures.user()))))
}

#Preview("Loading") {
    SettingsView(model: SettingsModel(client: FakeSettingsClient(me: .pending)))
}

#Preview("Error") {
    SettingsView(model: SettingsModel(client: FakeSettingsClient(me: .failure(TDLibError(code: 401, message: "Unauthorized")))))
}
