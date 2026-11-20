function facade()
    return {
        "sendPhoneNumber:",
        {"tdLogOutWithCompletion:", as = "logOutWithCompletion:"},
        {"tdCheckAuthenticationCodeWithCode:completion:", as = "checkAuthenticationCode:completion:"},
        {"tdCheckAuthenticationPasswordWithPassword:completion:", as = "checkAuthenticationPassword:completion:"},
        {"tdGetCountriesWithCompletion:", as = "countriesWithCompletion:"},
        {"tdGetCountryCodeWithCompletion:", as = "countryCodeWithCompletion:"},
        {"tdGetPhoneNumberInfoWithPhoneNumberPrefix:completion:", as = "phoneNumberInfoWithPhoneNumberPrefix:completion:"},
        {"tdResetAuthenticationEmailAddressWithCompletion:", as = "resetAuthenticationEmailAddressWithCompletion:"},
        {"tdReportAuthenticationCodeMissingWithMobileNetworkCode:completion:", as = "reportAuthenticationCodeMissingWithCompletion:", pin = {tdReportAuthenticationCodeMissingWithMobileNetworkCode = "@\"\""}},
        {"tdRequestAuthenticationPasswordRecoveryWithCompletion:", as = "requestAuthenticationPasswordRecoveryWithCompletion:"},
        {"tdDeleteAccountWithReason:password:completion:", as = "deleteAccountAfterForgottenPasswordWithCompletion:", pin = {tdDeleteAccountWithReason = "@\"Forgot password\"", password = "@\"\""}},
        {"tdRegisterUserWithFirstName:lastName:disableNotification:completion:", as = "registerUserWithFirstName:lastName:completion:", pin = {disableNotification = "NO"}},
        {"tdCheckAuthenticationPasswordRecoveryCodeWithRecoveryCode:completion:", as = "checkAuthenticationPasswordRecoveryCode:completion:"},
        {"tdRecoverAuthenticationPasswordWithRecoveryCode:tdNewPassword:tdNewHint:completion:", as = "recoverAuthenticationPasswordWithRecoveryCode:newPassword:newHint:completion:"},
    }
end
