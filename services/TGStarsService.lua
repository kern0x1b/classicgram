function facade()
    return {
        {"tdReuseStarSubscriptionWithSubscriptionId:completion:", as = "reuseStarSubscriptionWithSubscriptionId:completion:"},
        {"tdEditStarSubscriptionWithSubscriptionId:isCanceled:completion:", as = "editStarSubscriptionWithSubscriptionId:isCanceled:completion:"},
        {"tdAllowUnpaidMessagesFromUserWithUserId:refundPayments:completion:", as = "allowUnpaidMessagesFromUserWithUserId:refundPayments:completion:"},
        {"tdDisconnectAffiliateProgramWithAffiliate:url:completion:", as = "disconnectAffiliateProgramWithUrl:completion:", pin = {tdDisconnectAffiliateProgramWithAffiliate = "[[TDAffiliateTypeCurrentUser alloc] init]"}},
        {"tdConnectAffiliateProgramWithAffiliate:botUserId:completion:", as = "connectAffiliateProgramForBotWithUserId:completion:", pin = {tdConnectAffiliateProgramWithAffiliate = "[[TDAffiliateTypeCurrentUser alloc] init]"}},
    }
end
