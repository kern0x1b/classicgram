import TDLibSwift

enum SettingsPhone {
    static func display(_ info: PhoneNumberInfo, rawNumber: String) -> String {
        guard !info.formattedPhoneNumber.isEmpty else {
            return "+" + rawNumber
        }
        let dialled = info.countryCallingCode.isEmpty
            ? "+" + info.formattedPhoneNumber
            : "+" + info.countryCallingCode + " " + info.formattedPhoneNumber
        guard let name = info.country?.name, !name.isEmpty else {
            return dialled
        }
        return dialled + " (" + name + ")"
    }
}
