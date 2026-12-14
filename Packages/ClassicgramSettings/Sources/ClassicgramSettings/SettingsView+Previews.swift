import SwiftUI
import TDLibSwift

#Preview("Loaded") {
    SettingsView(model: SettingsModel(session: SettingsFixtures.session { function in
        function == "getMe" ? SettingsFixtures.user() : nil
    }))
}

#Preview("Loading") {
    SettingsView(model: SettingsModel(session: SettingsFixtures.session()))
}

#Preview("Error") {
    SettingsView(model: SettingsModel(session: SettingsFixtures.session { function in
        function == "getMe" ? TdError(code: 401, message: "Unauthorized") : nil
    }))
}
