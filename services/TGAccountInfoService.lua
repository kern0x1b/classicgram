function facade()
    return {
        "isPremiumAccount",
        {"tdGetMeWithCompletion:", as = "currentUserWithCompletion:"},
        {"tdGetPhoneNumberInfoWithPhoneNumberPrefix:completion:", as = "phoneNumberInfoWithPhoneNumberPrefix:completion:"},
        {"tdGetCountryCodeWithCompletion:", as = "countryCodeWithCompletion:"},
        {"tdGetCountriesWithCompletion:", as = "countriesWithCompletion:"},
        {"tdCheckPhoneNumberCodeWithCode:completion:", as = "checkPhoneNumberCode:completion:"},
        {"tdReportPhoneNumberCodeMissingWithMobileNetworkCode:completion:", as = "reportPhoneNumberCodeMissingWithMobileNetworkCode:completion:"},
        {"tdDeleteProfilePhotoWithProfilePhotoId:completion:", as = "deleteProfilePhotoWithProfilePhotoId:completion:"},
        {"tdSetBirthdateWithBirthdate:completion:", as = "setBirthdate:completion:"},
        {"tdSetPersonalChatWithChatId:completion:", as = "setPersonalChatWithChatId:completion:"},
        {"tdLogOutWithCompletion:", as = "logOutWithCompletion:"},
        {"tdDeleteAccountWithReason:password:completion:", as = "deleteAccountWithReason:password:completion:"},
        {"tdAcceptTermsOfServiceWithTermsOfServiceId:completion:", as = "acceptTermsOfServiceWithTermsOfServiceId:completion:"},
        {"tdToggleUsernameIsActiveWithUsername:isActive:completion:", as = "toggleUsername:isActive:completion:"},
        {"tdReorderActiveUsernamesWithUsernames:completion:", as = "reorderActiveUsernames:completion:"},
        "setLoginEmailAddress:completion:",
        "checkLoginEmailAddressCode:completion:",
        "resendLoginEmailAddressCodeWithCompletion:",
    }
end
