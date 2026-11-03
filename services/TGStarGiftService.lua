function facade()
    return {
        {"tdToggleGiftIsSavedWithReceivedGiftId:isSaved:completion:", as = "toggleGiftIsSavedWithReceivedGiftId:isSaved:completion:"},
        {"tdSellGiftWithBusinessConnectionId:receivedGiftId:completion:", as = "sellGiftWithReceivedGiftId:completion:", pin = {tdSellGiftWithBusinessConnectionId = "@\"\""}},
        {"tdSetUpgradedGiftColorsWithUpgradedGiftColorsId:completion:", as = "setUpgradedGiftColorsWithId:completion:"},
        {"tdCanSendGiftWithGiftId:completion:", as = "canSendGiftWithId:completion:"},
        {"tdSetGiftResalePriceWithReceivedGiftId:price:completion:", as = "setResalePriceWithReceivedGiftId:price:completion:"},
    }
end
