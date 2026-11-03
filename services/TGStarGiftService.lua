function facade()
    return {
        {"tdToggleGiftIsSavedWithReceivedGiftId:isSaved:completion:", as = "toggleGiftIsSavedWithReceivedGiftId:isSaved:completion:"},
        {"tdSellGiftWithBusinessConnectionId:receivedGiftId:completion:", as = "sellGiftWithReceivedGiftId:completion:", pin = {tdSellGiftWithBusinessConnectionId = "@\"\""}},
        {"tdSetUpgradedGiftColorsWithUpgradedGiftColorsId:completion:", as = "setUpgradedGiftColorsWithId:completion:"},
        {"tdCanSendGiftWithGiftId:completion:", as = "canSendGiftWithId:completion:"},
        {"tdSetGiftResalePriceWithReceivedGiftId:price:completion:", as = "setResalePriceWithReceivedGiftId:price:completion:"},
        {"tdGetAvailableGiftsWithCompletion:", as = "availableGiftsWithCompletion:"},
        {"tdGetGiftUpgradePreviewWithRegularGiftId:completion:", as = "giftUpgradePreviewWithRegularGiftId:completion:"},
        {"tdSearchGiftsForResaleWithGiftId:order:forCrafting:forStars:attributes:offset:limit:completion:", as = "searchGiftsForResaleWithGiftId:order:forCrafting:forStars:attributes:offset:limit:completion:"},
        {"tdSendResoldGiftWithGiftName:ownerId:price:text:isPrivate:completion:", as = "sendResoldGiftWithGiftName:ownerId:price:text:isPrivate:completion:"},
        {"tdSendGiftWithGiftId:ownerId:text:isPrivate:payForUpgrade:completion:", as = "sendGiftWithGiftId:ownerId:text:isPrivate:payForUpgrade:completion:"},
    }
end
