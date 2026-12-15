import Foundation

public enum ClassicgramText {
    public static func string(_ key: String.LocalizationValue) -> String {
        String(localized: key, bundle: .module)
    }

    public static func resource(_ key: String.LocalizationValue) -> LocalizedStringResource {
        LocalizedStringResource(key, bundle: .atURL(Bundle.module.bundleURL))
    }
}
