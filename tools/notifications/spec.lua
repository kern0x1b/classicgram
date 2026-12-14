function entries()
    return {
        {name = "TGAccentColorCatalogDidChangeNotification"},
        {name = "TGAccountCachesWillResetNotification"},
        {name = "TGAccountDidSwitchNotification"},
        {name = "TGAccountSignOutFailedNotification"},
        {name = "TGAccountSlotRecoveredNotification", fields = {
            {name = "waitsForFirstLayout", type = "bool"},
        }},
        {name = "TGAccountWillSwitchNotification"},
        {name = "TGAccountsDidChangeNotification"},
        {name = "TGAgeVerificationParametersDidChangeNotification"},
        {name = "TGAiWritingStylesDidChangeNotification"},
        {name = "TGAnimatedEmojiClickedNotification", fields = {
            {name = "chatId", type = "int64"},
            {name = "stickerFileId", type = "int64"},
            {name = "isAnimated", type = "bool"},
        }},
        {name = "TGArchivedChatsDidChangeNotification"},
        {name = "TGAudioMetadataChangedNotification", fields = {
            {name = "fileId", type = "int64"},
        }},
        {name = "TGAuthStateDidChangeNotification", fields = {
            {name = "authState", type = "int32"},
        }},
        {name = "TGCallPeerMediaStateDidChangeNotification", fields = {
            {name = "audioMuted", type = "bool"},
            {name = "videoPaused", type = "bool"},
        }},
        {name = "TGCallStateDidChangeNotification"},
        {name = "TGCallVideoStateDidChangeNotification"},
        {name = "TGCallsTabVisibilityChangedNotification"},
        {name = "TGChatActionBarDidChangeNotification", fields = {
            {name = "chatId", type = "int64"},
            {name = "actionBar", key = "action_bar", type = "object", class = "TDChatActionBar", header = "TDChatActionBar.h", optional = true},
        }},
        {name = "TGChatActionUpdateNotification", fields = {
            {name = "update", type = "object", class = "TDUpdateChatAction", header = "TDUpdateChatAction.h"},
        }},
        {name = "TGChatActionsResetNotification"},
        {name = "TGChatActionDidChangeNotification", fields = {
            {name = "chatId", type = "int64"},
            {name = "topicId", type = "int64"},
            {name = "text", key = "action", type = "string", optional = true},
        }},
        {name = "TGChatAppearanceCatalogDidChangeNotification"},
        {name = "TGChatBackgroundDidChangeNotification", fields = {
            {name = "chatId", type = "number", optional = true},
        }},
        {name = "TGChatDraftDidChangeNotification", fields = {
            {name = "chatId", type = "int64"},
        }},
        {name = "TGChatEmojiStatusDidChangeNotification", fields = {
            {name = "chatId", type = "int64"},
        }},
        {name = "TGChatFoldersDidChangeNotification"},
        {name = "TGChatHasScheduledMessagesDidChangeNotification", fields = {
            {name = "chatId", type = "int64"},
        }},
        {name = "TGChatIsTranslatableDidChangeNotification", fields = {
            {name = "chatId", type = "int64"},
        }},
        {name = "TGChatListFirstLayoutCommittedNotification"},
        {name = "TGChatMemberDidChangeNotification", fields = {
            {name = "chatId", type = "int64"},
            {name = "userId", type = "int64"},
        }},
        {name = "TGChatMessageAutoDeleteTimeDidChangeNotification", fields = {
            {name = "chatId", type = "int64"},
        }},
        {name = "TGChatMessageSenderDidChangeNotification", fields = {
            {name = "chatId", type = "int64"},
            {name = "senderId", type = "int64"},
            {name = "isChat", type = "bool"},
        }},
        {name = "TGChatNotificationSettingsDidChangeNotification", fields = {
            {name = "chatId", type = "int64"},
        }},
        {name = "TGChatOnlineMemberCountDidChangeNotification", fields = {
            {name = "chatId", type = "int64"},
            {name = "onlineMemberCount", type = "int32"},
        }},
        {name = "TGChatPendingJoinRequestsDidChangeNotification", fields = {
            {name = "chatId", type = "int64"},
            {name = "pendingJoinRequests", type = "object", class = "TDChatJoinRequestsInfo", header = "TDChatJoinRequestsInfo.h", optional = true},
        }},
        {name = "TGChatPermissionsDidChangeNotification", fields = {
            {name = "chatId", type = "number", optional = true},
        }},
        {name = "TGChatPinnedMessagesDidChangeNotification", fields = {
            {name = "chatId", type = "int64"},
        }},
        {name = "TGChatProtectedContentDidChangeNotification", fields = {
            {name = "chatId", type = "int64"},
            {name = "hasProtectedContent", type = "bool"},
        }},
        {name = "TGChatReadOutboxDidChangeNotification", fields = {
            {name = "chatId", type = "int64"},
        }},
        {name = "TGChatSlowModeDelayDidChangeNotification", fields = {
            {name = "chatId", type = "int64"},
            {name = "slowModeDelay", type = "int32"},
        }},
        {name = "TGChatThemeDidChangeNotification", fields = {
            {name = "chatId", type = "int64"},
        }},
        {name = "TGChatUnreadMentionsDidChangeNotification", fields = {
            {name = "chatId", type = "int64"},
        }},
        {name = "TGChatUnreadReactionsDidChangeNotification", fields = {
            {name = "chatId", type = "int64"},
        }},
        {name = "TGChatVideoChatDidChangeNotification", fields = {
            {name = "chatId", type = "int64"},
        }},
        {name = "TGChatsDidChangeNotification"},
        {name = "TGClientAccountStateDidResetNotification"},
        {name = "TGClientConnectionReadyNotification"},
        {name = "TGClientDataReceivedNotification"},
        {name = "TGClientCallSignalingReceivedNotification", fields = {
            {name = "update", type = "object", class = "TDUpdateNewCallSignalingData", header = "TDUpdateNewCallSignalingData.h"},
        }},
        {name = "TGClientCallUpdateNotification", fields = {
            {name = "update", type = "object", class = "TDUpdateCall", header = "TDUpdateCall.h"},
        }},
        {name = "TGClientDidLogOutNotification"},
        {name = "TGClientTDLibHandleOpenedNotification", fields = {
            {name = "handle", type = "int64"},
        }},
        {name = "TGClientErrorNotification", fields = {
            {name = "title", type = "string"},
            {name = "message", type = "string"},
            {name = "resetsLocalData", type = "bool"},
        }},
        {name = "TGClientFloodWaitNotification", fields = {
            {name = "seconds", type = "int32"},
        }},
        {name = "TGCloseBirthdaysDidChangeNotification"},
        {name = "TGConnectionStateDidChangeNotification", fields = {
            {name = "state", type = "int32"},
            {name = "title", type = "string", optional = true},
        }},
        {name = "TGContactsDidChangeNotification"},
        {name = "TGCustomEmojiImagesDidChangeNotification"},
        {name = "TGDatabaseDidResetNotification"},
        {name = "TGDefaultBackgroundDidChangeNotification", fields = {
            {name = "background", type = "object", class = "TDBackground", header = "TDBackground.h", optional = true},
        }},
        {name = "TGDirectMessagesChatTopicsUpdatedNotification", fields = {
            {name = "chatId", type = "int64"},
        }},
        {name = "TGDiskCacheAccountScopeChangedNotification"},
        {name = "TGDownloadsDidChangeNotification"},
        {name = "TGFavoriteStickersDidChangeNotification"},
        {name = "TGFileProgressDidChangeNotification", fields = {
            {name = "fileId", type = "int64"},
            {name = "progress", type = "float"},
        }},
        {name = "TGFileStateDidChangeNotification", fields = {
            {name = "fileId", type = "int64"},
        }},
        {name = "TGForumTopicDidChangeNotification", fields = {
            {name = "chatId", type = "int64"},
            {name = "topicId", type = "int32"},
        }},
        {name = "TGFreezeStateDidChangeNotification"},
        {name = "TGGroupCallDidChangeNotification", fields = {
            {name = "groupCallId", type = "int32"},
        }},
        {name = "TGInstalledStickerSetsDidChangeNotification", fields = {
            {name = "stickerType", type = "object", class = "TDStickerType", header = "TDStickerType.h", optional = true},
        }},
        {name = "TGLiveLocationActiveDidChangeNotification", fields = {
            {name = "active", type = "bool"},
        }},
        {name = "TGLiveLocationDidChangeNotification"},
        {name = "TGLiveLocationShareFailedNotification", fields = {
            {name = "chatId", type = "int64"},
            {name = "reason", type = "string"},
        }},
        {name = "TGLocalizationDidChangeNotification"},
        {name = "TGMessageDidChangeNotification", fields = {
            {name = "chatId", type = "int64"},
            {name = "message", type = "object", class = "TGMessagePresentation", header = "TGMessagePresentation.h", optional = true},
            {name = "deletedId", type = "number", optional = true},
        }},
        {name = "TGMessageInteractionInfoDidChangeNotification", fields = {
			{name = "chatId", type = "int64"},
			{name = "messageId", type = "int64"},
			{name = "chips", type = "array"},
			{name = "reactions", type = "string"},
			{name = "views", type = "int64"},
		}},
        {name = "TGMusicPlayerProgressNotification"},
        {name = "TGMusicPlayerStateChangedNotification"},
        {name = "TGMusicPlayerDidStartNotification"},
        {name = "TGMusicPlayerBarRequestedNotification"},
        {name = "TGMusicPlayerPresentAlertNotification", fields = {
            {name = "message", type = "string"},
        }},
        {name = "TGNotificationManagerDidRequestOpenChatNotification", fields = {
            {name = "chatId", type = "int64"},
            {name = "title", type = "string"},
            {name = "body", type = "string", optional = true},
        }},
        {name = "TGNotificationManagerDidRequestBannerNotification", fields = {
            {name = "chatId", type = "int64"},
            {name = "title", type = "string"},
            {name = "body", type = "string", optional = true},
        }},
        {name = "TGNotificationUpdateNotification", fields = {
            {name = "update", type = "object", class = "TDUpdate", header = "TDUpdate.h"},
        }},
        {name = "TGPasscodeLockDidUnlockNotification"},
        {name = "TGPasscodeLockPresentationChangedNotification", fields = {
            {name = "visible", type = "bool"},
            {name = "askForIt", type = "bool"},
            {name = "animated", type = "bool"},
        }},
        {name = "TGPasscodeLockHideRequestedNotification"},
        {name = "TGPasscodeLockPresentRequestedNotification", fields = {
            {name = "askForIt", type = "bool"},
        }},
        {name = "TGPasscodeLockUnlockAnimationRequestedNotification"},
        {name = "TGPollDidChangeNotification", fields = {
            {name = "poll", type = "object", class = "TDPoll", header = "TDPoll.h"},
        }},
        {name = "TGPreferenceChatListLayoutChangedNotification"},
        {name = "TGProxyListDidChangeNotification"},
        {name = "TGQuickReplyShortcutMessagesUpdatedNotification", fields = {
            {name = "shortcutId", type = "int64"},
        }},
        {name = "TGQuickReplyShortcutsUpdatedNotification"},
        {name = "TGReactionCachesResetNotification"},
        {name = "TGReactionCustomEmojiResolvedNotification"},
        {name = "TGRecentStickersDidChangeNotification"},
        {name = "TGRemoteImageMemoryPurgeRequestedNotification"},
        {name = "TGSavedAnimationsDidChangeNotification"},
        {name = "TGSavedMessagesTagsDidChangeNotification", fields = {
            {name = "topicId", key = "TGSavedMessagesTagsTopicIdKey", type = "int64"},
        }},
        {name = "TGScopeNotificationSettingsDidChangeNotification", fields = {
            {name = "scope", type = "string"},
        }},
        {name = "TGSecretChatStateDidChangeNotification", fields = {
            {name = "secretChatId", type = "int64"},
        }},
        {name = "TGServiceNotificationDidArriveNotification", fields = {
            {name = "text", type = "string"},
            {name = "needsLogOut", type = "bool"},
        }},
        {name = "TGSpeechRecognitionTrialDidChangeNotification"},
        {name = "TGStarBalanceDidChangeNotification", fields = {
            {name = "stars", type = "int64"},
            {name = "nanos", type = "int32"},
        }},
        {name = "TGStoryComposerCancelAllRequestedNotification"},
        {name = "TGStoryUpdateNotification", fields = {
			{name = "update", type = "object", class = "TDUpdate", header = "TDUpdate.h"},
		}},
        {name = "TGTermsOfServiceDidChangeNotification"},
        {name = "TGThemeChangedNotification"},
        {name = "TGTrendingStickerSetsDidChangeNotification", fields = {
            {name = "stickerType", type = "object", class = "TDStickerType", header = "TDStickerType.h", optional = true},
        }},
        {name = "TGUnconfirmedSessionDidChangeNotification", fields = {
            {name = "unconfirmedSessionCount", type = "int32"},
        }},
        {name = "TGUnreadChatCountDidChangeNotification", fields = {
            {name = "listId", type = "int32"},
            {name = "unreadChats", type = "int32"},
            {name = "unmutedUnreadChats", type = "int32"},
        }},
        {name = "TGUnreadMessageCountDidChangeNotification", fields = {
            {name = "listId", type = "int32"},
            {name = "unreadCount", type = "int32"},
            {name = "unmutedUnreadCount", type = "int32"},
        }},
        {name = "TGUserBlockedStateDidChangeNotification", fields = {
            {name = "peerId", type = "int64"},
        }},
        {name = "TGUserProfileDidChangeNotification", fields = {
            {name = "userId", type = "int64"},
        }},
        {name = "TGUserStatusDidChangeNotification", fields = {
            {name = "userId", type = "int64"},
            {name = "status", type = "dictionary"},
        }},
        {name = "TGWebBrowserSettingsDidChangeNotification"},
        {name = "UIApplicationDidBecomeActiveNotification", system = true, class = "TGApplicationDidBecomeActive"},
        {name = "UIApplicationDidChangeStatusBarOrientationNotification", system = true, class = "TGApplicationDidChangeStatusBarOrientation"},
        {name = "UIApplicationDidEnterBackgroundNotification", system = true, class = "TGApplicationDidEnterBackground"},
        {name = "UIApplicationDidReceiveMemoryWarningNotification", system = true, class = "TGApplicationDidReceiveMemoryWarning"},
        {name = "UIApplicationWillChangeStatusBarOrientationNotification", system = true, class = "TGApplicationWillChangeStatusBarOrientation"},
        {name = "UIApplicationWillEnterForegroundNotification", system = true, class = "TGApplicationWillEnterForeground"},
        {name = "UIApplicationWillTerminateNotification", system = true, class = "TGApplicationWillTerminate"},
        {name = "UIKeyboardWillChangeFrameNotification", system = true, class = "TGKeyboardWillChangeFrame", fields = {
            {name = "frame", key = "UIKeyboardFrameEndUserInfoKey", type = "rect"},
            {name = "duration", key = "UIKeyboardAnimationDurationUserInfoKey", type = "double"},
            {name = "curve", key = "UIKeyboardAnimationCurveUserInfoKey", type = "int64"},
        }},
        {name = "UIKeyboardWillHideNotification", system = true, class = "TGKeyboardWillHide", fields = {
            {name = "frame", key = "UIKeyboardFrameEndUserInfoKey", type = "rect"},
            {name = "duration", key = "UIKeyboardAnimationDurationUserInfoKey", type = "double"},
            {name = "curve", key = "UIKeyboardAnimationCurveUserInfoKey", type = "int64"},
        }},
        {name = "UIKeyboardWillShowNotification", system = true, class = "TGKeyboardWillShow", fields = {
            {name = "frame", key = "UIKeyboardFrameEndUserInfoKey", type = "rect"},
            {name = "duration", key = "UIKeyboardAnimationDurationUserInfoKey", type = "double"},
            {name = "curve", key = "UIKeyboardAnimationCurveUserInfoKey", type = "int64"},
        }},
        {name = "AVAudioSessionInterruptionNotification", system = true, framework = "AVFoundation", class = "TGAVAudioSessionInterruption", fields = {
            {name = "interruptionType", key = "AVAudioSessionInterruptionTypeKey", type = "number", optional = true},
            {name = "interruptionOptions", key = "AVAudioSessionInterruptionOptionKey", type = "number", optional = true},
        }},
        {name = "AVAudioSessionRouteChangeNotification", system = true, framework = "AVFoundation", class = "TGAVAudioSessionRouteChange"},
        {name = "AVCaptureSessionRuntimeErrorNotification", system = true, framework = "AVFoundation", class = "TGAVCaptureSessionRuntimeError"},
        {name = "AVCaptureSessionWasInterruptedNotification", system = true, framework = "AVFoundation", class = "TGAVCaptureSessionWasInterrupted"},
        {name = "AVCaptureSessionInterruptionEndedNotification", system = true, framework = "AVFoundation", class = "TGAVCaptureSessionInterruptionEnded"},
        {name = "AVPlayerItemDidPlayToEndTimeNotification", system = true, framework = "AVFoundation", class = "TGAVPlayerItemDidPlayToEndTime"},
        {name = "MPMoviePlayerPlaybackDidFinishNotification", system = true, framework = "MediaPlayer", class = "TGMPMoviePlayerPlaybackDidFinish"},
    }
end
