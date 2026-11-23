function facade()
    return {
        "passwordStateWithCompletion:",
        "setPasswordWithOldPassword:newPassword:hint:recoveryEmail:completion:",
        "disablePasswordWithOldPassword:completion:",
        "recoveryEmailWithPassword:completion:",
        "requestPasswordRecoveryWithCompletion:",
        "resetPasswordWithCompletion:",
        {"tdSetRecoveryEmailAddressWithPassword:tdNewRecoveryEmailAddress:completion:", as = "setRecoveryEmailAddressWithPassword:newRecoveryEmailAddress:completion:"},
        {"tdCheckRecoveryEmailAddressCodeWithCode:completion:", as = "checkRecoveryEmailAddressCode:completion:"},
        {"tdResendRecoveryEmailAddressCodeWithCompletion:", as = "resendRecoveryEmailAddressCodeWithCompletion:"},
        {"tdCancelRecoveryEmailAddressVerificationWithCompletion:", as = "cancelRecoveryEmailAddressVerificationWithCompletion:"},
        {"tdCheckPasswordRecoveryCodeWithRecoveryCode:completion:", as = "checkPasswordRecoveryCode:completion:"},
        {"tdRecoverPasswordWithRecoveryCode:tdNewPassword:tdNewHint:completion:", as = "recoverPasswordWithRecoveryCode:newPassword:newHint:completion:"},
        {"tdCancelPasswordResetWithCompletion:", as = "cancelPasswordResetWithCompletion:"},
    }
end
