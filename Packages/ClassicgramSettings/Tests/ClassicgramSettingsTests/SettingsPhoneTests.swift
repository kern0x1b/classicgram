import Foundation
import Testing
import TDLibSwift
@testable import ClassicgramSettings

struct SettingsPhoneTests {
    private func info(code: String, formatted: String, country: String?) -> PhoneNumberInfo {
        PhoneNumberInfo(
            country: country.map {
                CountryInfo(countryCode: "XX", name: $0, englishName: $0, flagEmoji: "", isHidden: false, callingCodes: [code])
            },
            countryCallingCode: code,
            formattedPhoneNumber: formatted,
            isAnonymous: false
        )
    }

    @Test func unitedStatesElevenDigitNumber() {
        let text = SettingsPhone.display(
            info(code: "1", formatted: "(555) 555-0100", country: "United States"),
            rawNumber: "15555550100"
        )
        #expect(text == "+1 (555) 555-0100 (United States)")
    }

    @Test func russianElevenDigitNumber() {
        let text = SettingsPhone.display(
            info(code: "7", formatted: "912 345-67-89", country: "Russia"),
            rawNumber: "79123456789"
        )
        #expect(text == "+7 912 345-67-89 (Russia)")
    }

    @Test func numberWithoutCountryNameOmitsTheSuffix() {
        let text = SettingsPhone.display(
            info(code: "1", formatted: "(555) 555-0100", country: nil),
            rawNumber: "15555550100"
        )
        #expect(text == "+1 (555) 555-0100")
    }

    @Test func serviceNumberWithoutCallingCode() {
        let text = SettingsPhone.display(
            info(code: "", formatted: "4242", country: nil),
            rawNumber: "4242"
        )
        #expect(text == "+4242")
    }

    @Test func emptyFormattingKeepsEveryRawDigit() {
        let text = SettingsPhone.display(
            info(code: "1", formatted: "", country: nil),
            rawNumber: "15555550100"
        )
        #expect(text == "+15555550100")
    }
}

@MainActor
struct SettingsPhoneModelTests {
    @Test func loadShowsTheFormattedPhoneFromTDLib() async {
        let session = SettingsFixtures.session { function in
            if function == "getMe" {
                return SettingsFixtures.user(phoneNumber: "15555550100")
            }
            if function == "getPhoneNumberInfo" {
                return PhoneNumberInfo(
                    country: nil,
                    countryCallingCode: "1",
                    formattedPhoneNumber: "(555) 555-0100",
                    isAnonymous: false
                )
            }
            return nil
        }
        let model = SettingsModel(session: session)

        await model.load()

        #expect(model.phone == "+1 (555) 555-0100")
        #expect(model.content.phone == "+1 (555) 555-0100")
    }

    @Test func failedPhoneInfoLeavesThePhoneEmpty() async {
        let session = SettingsFixtures.session { function in
            if function == "getMe" {
                return SettingsFixtures.user(phoneNumber: "15555550100")
            }
            return TdError(code: 400, message: "Bad Request")
        }
        let model = SettingsModel(session: session)

        await model.load()

        #expect(model.state == .loaded)
        #expect(model.phone == nil)
    }
}
