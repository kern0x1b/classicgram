import TDLibSwift

@MainActor
enum UpdateRouter {
    static func route(_ update: Update, in session: AccountSession) async {
        switch update {
        case .updateAuthorizationState(let change):
            await session.authorizationChanged(change.authorizationState)
        case .updateConnectionState(let change):
            session.connectionChanged(change.state)
        case .updateOption(let change):
            session.options.apply(change)
        case .updateUser(let change):
            session.users.apply(change)
        case .updateUserStatus(let change):
            session.users.apply(change)
        case .updateUserFullInfo(let change):
            session.users.apply(change)
        case .updateNewChat(let change):
            session.chats.apply(change)
        case .updateChatTitle(let change):
            session.chats.apply(change)
        case .updateChatPhoto(let change):
            session.chats.apply(change)
        case .updateChatLastMessage(let change):
            session.chats.apply(change)
        case .updateChatPosition(let change):
            session.chats.apply(change)
        case .updateChatReadInbox(let change):
            session.chats.apply(change)
        case .updateChatReadOutbox(let change):
            session.chats.apply(change)
        case .updateChatDraftMessage(let change):
            session.chats.apply(change)
        case .updateChatNotificationSettings(let change):
            session.chats.apply(change)
        case .updateChatIsMarkedAsUnread(let change):
            session.chats.apply(change)
        case .updateChatUnreadMentionCount(let change):
            session.chats.apply(change)
        case .updateChatUnreadReactionCount(let change):
            session.chats.apply(change)
        case .updateChatAddedToList(let change):
            session.chats.apply(change)
        case .updateChatRemovedFromList(let change):
            session.chats.apply(change)
        case .updateScopeNotificationSettings(let change):
            session.chats.apply(change)
        case .updateSupergroup(let change):
            session.supergroups.apply(change)
        case .updateFile(let change):
            session.files.apply(change)
        case .updateAccentColors,
            .updateActiveEmojiReactions,
            .updateActiveGiftAuctions,
            .updateActiveLiveLocationMessages,
            .updateActiveNotifications,
            .updateAgeVerificationParameters,
            .updateAllowedBotUsernamePremiumSuffixes,
            .updateAnimatedEmojiMessageClicked,
            .updateAnimationSearchParameters,
            .updateApplicationRecaptchaVerificationRequired,
            .updateApplicationVerificationRequired,
            .updateAttachmentMenuBots,
            .updateAutosaveSettings,
            .updateAvailableMessageEffects,
            .updateBasicGroup,
            .updateBasicGroupFullInfo,
            .updateBusinessConnection,
            .updateBusinessMessageEdited,
            .updateBusinessMessagesDeleted,
            .updateCall,
            .updateChatAccentColors,
            .updateChatAction,
            .updateChatActionBar,
            .updateChatActiveStories,
            .updateChatAvailableReactions,
            .updateChatBackground,
            .updateChatBlockList,
            .updateChatBoost,
            .updateChatBusinessBotManageBar,
            .updateChatDefaultDisableNotification,
            .updateChatEmojiStatus,
            .updateChatFolders,
            .updateChatHasProtectedContent,
            .updateChatHasScheduledMessages,
            .updateChatHasWelcomeMessages,
            .updateChatIsTranslatable,
            .updateChatJoinResult,
            .updateChatMember,
            .updateChatMessageAutoDeleteTime,
            .updateChatMessageSender,
            .updateChatOnlineMemberCount,
            .updateChatPendingJoinRequests,
            .updateChatPermissions,
            .updateChatReplyMarkup,
            .updateChatRevenueAmount,
            .updateChatTextCompositionParameters,
            .updateChatTheme,
            .updateChatUnreadPollVoteCount,
            .updateChatVideoChat,
            .updateChatViewAsTopics,
            .updateChatWelcomeMessages,
            .updateCommunity,
            .updateCommunityFullInfo,
            .updateContactCloseBirthdays,
            .updateDefaultBackground,
            .updateDefaultPaidReactionType,
            .updateDefaultReactionType,
            .updateDeleteMessages,
            .updateDiceEmojis,
            .updateDirectMessagesChatTopic,
            .updateEmojiChatThemes,
            .updateFavoriteStickers,
            .updateFileAddedToDownloads,
            .updateFileDownload,
            .updateFileDownloads,
            .updateFileGenerationStart,
            .updateFileGenerationStop,
            .updateFileRemovedFromDownloads,
            .updateForumTopic,
            .updateForumTopicInfo,
            .updateFreezeState,
            .updateGiftAuctionState,
            .updateGramRevenueStatus,
            .updateGroupCall,
            .updateGroupCallMessageLevels,
            .updateGroupCallMessageSendFailed,
            .updateGroupCallMessagesDeleted,
            .updateGroupCallParticipant,
            .updateGroupCallParticipants,
            .updateGroupCallVerificationState,
            .updateHavePendingNotifications,
            .updateInstalledStickerSets,
            .updateLanguagePackStrings,
            .updateLiveStoryTopDonors,
            .updateManagedBot,
            .updateMessageContainsUnreadPollVotes,
            .updateMessageContent,
            .updateMessageContentOpened,
            .updateMessageEdited,
            .updateMessageEphemeralContent,
            .updateMessageFactCheck,
            .updateMessageInteractionInfo,
            .updateMessageIsPinned,
            .updateMessageLiveLocationViewed,
            .updateMessageMentionRead,
            .updateMessageReaction,
            .updateMessageReactions,
            .updateMessageSendAcknowledged,
            .updateMessageSendFailed,
            .updateMessageSendSucceeded,
            .updateMessageSuggestedPostInfo,
            .updateMessageUnreadReactions,
            .updateNewBusinessCallbackQuery,
            .updateNewBusinessMessage,
            .updateNewCallSignalingData,
            .updateNewCallbackQuery,
            .updateNewChatJoinRequest,
            .updateNewChosenInlineResult,
            .updateNewCustomEvent,
            .updateNewCustomQuery,
            .updateNewGroupCallMessage,
            .updateNewGroupCallPaidReaction,
            .updateNewGuestQuery,
            .updateNewInlineCallbackQuery,
            .updateNewInlineQuery,
            .updateNewInlineWidgetQuery,
            .updateNewMessage,
            .updateNewOauthRequest,
            .updateNewPreCheckoutQuery,
            .updateNewShippingQuery,
            .updateNewWidgetCopyQuery,
            .updateNewWidgetQuery,
            .updateNotification,
            .updateNotificationGroup,
            .updateOwnedGramCount,
            .updateOwnedStarCount,
            .updatePaidMediaPurchased,
            .updatePendingMessage,
            .updatePoll,
            .updatePollAnswer,
            .updateProfileAccentColors,
            .updateQuickReplyShortcut,
            .updateQuickReplyShortcutDeleted,
            .updateQuickReplyShortcutMessages,
            .updateQuickReplyShortcuts,
            .updateReactionNotificationSettings,
            .updateRecentStickers,
            .updateSavedAnimations,
            .updateSavedMessagesTags,
            .updateSavedMessagesTopic,
            .updateSavedMessagesTopicCount,
            .updateSavedNotificationSounds,
            .updateSecretChat,
            .updateServiceNotification,
            .updateSpeechRecognitionInFile,
            .updateSpeechRecognitionTrial,
            .updateSpeedLimitNotification,
            .updateStakeDiceState,
            .updateStarRevenueStatus,
            .updateStickerSet,
            .updateStopMessageDraft,
            .updateStory,
            .updateStoryDeleted,
            .updateStoryListChatCount,
            .updateStoryPostFailed,
            .updateStoryPostSucceeded,
            .updateStoryStealthMode,
            .updateSuggestedActions,
            .updateSupergroupFullInfo,
            .updateTermsOfService,
            .updateTextCompositionStyles,
            .updateTonWalletGaslessTransfersInfo,
            .updateTonWalletState,
            .updateTonWalletTonConnectSession,
            .updateTonWalletTonConnectSessionDisconnectRequired,
            .updateTopicMessageCount,
            .updateTrendingStickerSets,
            .updateTrustedMiniAppBots,
            .updateUnconfirmedSession,
            .updateUnreadChatCount,
            .updateUnreadMessageCount,
            .updateUserPrivacySettingRules,
            .updateUserSubscription,
            .updateVideoPublished,
            .updateWebAppMessageSent,
            .updateWebBrowserSettings,
            .updateWebProxyCarrierClosed,
            .updateWebProxyCarrierData,
            .updateWebProxyCarrierOpened:
            break
        }
    }
}
