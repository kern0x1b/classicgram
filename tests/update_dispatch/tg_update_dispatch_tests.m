#import "tg_update_dispatch_tests.h"
#import "TDFixtures.h"
#import "TDLib.h"
#import "TGClient+UpdateHandling.h"
#import "TGDecodeFault.h"
#import "TGUpdateRoute.h"
#import "TGClient+MessageContent.h"
#import "../update_replay/tg_update_replay_harness.h"

static NSArray<NSString *> *TGUpdateDispatchTypeNames(void) {
	return @[
		@"updateAccentColors",
		@"updateActiveNotifications",
		@"updateAgeVerificationParameters",
		@"updateAnimatedEmojiMessageClicked",
		@"updateAuthorizationState",
		@"updateAutosaveSettings",
		@"updateAvailableMessageEffects",
		@"updateBasicGroup",
		@"updateCall",
		@"updateChatAction",
		@"updateChatActionBar",
		@"updateChatActiveStories",
		@"updateChatBackground",
		@"updateChatBlockList",
		@"updateChatDraftMessage",
		@"updateChatEmojiStatus",
		@"updateChatFolders",
		@"updateChatHasProtectedContent",
		@"updateChatHasScheduledMessages",
		@"updateChatIsMarkedAsUnread",
		@"updateChatIsTranslatable",
		@"updateChatLastMessage",
		@"updateChatMember",
		@"updateChatMessageAutoDeleteTime",
		@"updateChatMessageSender",
		@"updateChatNotificationSettings",
		@"updateChatOnlineMemberCount",
		@"updateChatPendingJoinRequests",
		@"updateChatPermissions",
		@"updateChatPhoto",
		@"updateChatPosition",
		@"updateChatReadInbox",
		@"updateChatReadOutbox",
		@"updateChatTheme",
		@"updateChatTitle",
		@"updateChatUnreadMentionCount",
		@"updateChatUnreadReactionCount",
		@"updateChatVideoChat",
		@"updateConnectionState",
		@"updateContactCloseBirthdays",
		@"updateDefaultBackground",
		@"updateDefaultPaidReactionType",
		@"updateDefaultReactionType",
		@"updateDeleteMessages",
		@"updateDirectMessagesChatTopic",
		@"updateEmojiChatThemes",
		@"updateFavoriteStickers",
		@"updateFile",
		@"updateFileAddedToDownloads",
		@"updateFileDownloads",
		@"updateFileRemovedFromDownloads",
		@"updateForumTopic",
		@"updateForumTopicInfo",
		@"updateFreezeState",
		@"updateGroupCall",
		@"updateGroupCallParticipant",
		@"updateHavePendingNotifications",
		@"updateInstalledStickerSets",
		@"updateMessageContent",
		@"updateMessageContentOpened",
		@"updateMessageEdited",
		@"updateMessageFactCheck",
		@"updateMessageInteractionInfo",
		@"updateMessageIsPinned",
		@"updateMessageMentionRead",
		@"updateMessageSendFailed",
		@"updateMessageSendSucceeded",
		@"updateMessageSuggestedPostInfo",
		@"updateMessageUnreadReactions",
		@"updateNewCallSignalingData",
		@"updateNewChat",
		@"updateNewMessage",
		@"updateNotification",
		@"updateNotificationGroup",
		@"updateOption",
		@"updatePoll",
		@"updateProfileAccentColors",
		@"updateQuickReplyShortcut",
		@"updateQuickReplyShortcutDeleted",
		@"updateQuickReplyShortcutMessages",
		@"updateQuickReplyShortcuts",
		@"updateReactionNotificationSettings",
		@"updateRecentStickers",
		@"updateSavedAnimations",
		@"updateSavedMessagesTags",
		@"updateSavedMessagesTopic",
		@"updateSavedMessagesTopicCount",
		@"updateScopeNotificationSettings",
		@"updateSecretChat",
		@"updateServiceNotification",
		@"updateSpeechRecognitionTrial",
		@"updateStory",
		@"updateStoryDeleted",
		@"updateStoryListChatCount",
		@"updateStoryPostFailed",
		@"updateStoryPostSucceeded",
		@"updateStoryStealthMode",
		@"updateSupergroup",
		@"updateSupergroupFullInfo",
		@"updateTermsOfService",
		@"updateTextCompositionStyles",
		@"updateTrendingStickerSets",
		@"updateUnconfirmedSession",
		@"updateUnreadChatCount",
		@"updateUnreadMessageCount",
		@"updateUser",
		@"updateUserFullInfo",
		@"updateUserStatus",
		@"updateWebBrowserSettings",
	];
}

static NSSet<NSString *> *TGUpdateDispatchHostUnlinked(void) {
	return [NSSet setWithObjects:@"updateCall", @"updateNewCallSignalingData", nil];
}

static NSDictionary<NSString *, NSDictionary *> *TGUpdateDispatchOverrides(void) {
	return @{
		@"updateAnimatedEmojiMessageClicked" : @{@"sticker" : TDFixtureJSON(@"sticker", @{@"sticker" : TDFixtureJSON(@"file", @{@"id" : @7})})},
		@"updateAuthorizationState" : @{@"authorization_state" : TDFixtureJSON(@"authorizationStateReady", @{})},
		@"updateConnectionState" : @{@"state" : TDFixtureJSON(@"connectionStateReady", @{})},
		@"updateSupergroupFullInfo" : @{@"supergroup_full_info" : TDFixtureJSON(@"supergroupFullInfo", @{})},
		@"updateUnreadChatCount" : @{@"chat_list" : TDFixtureJSON(@"chatListMain", @{})},
		@"updateUnreadMessageCount" : @{@"chat_list" : TDFixtureJSON(@"chatListMain", @{})},
	};
}

TGTestOutcome TGUpdateDispatchEveryConsumedKindIsFaultFreeAndDispatches(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGClient *client = TGReplayNewClient();
	NSDictionary *overrides = TGUpdateDispatchOverrides();
	NSMutableSet<NSNumber *> *covered = [NSMutableSet set];

	for (NSString *typeName in TGUpdateDispatchTypeNames()) {
		TDUpdateKind kind = TDUpdateKindForTypeName(typeName);
		TGUpdateGroup expected = TGUpdateGroupForKind(kind);
		[covered addObject:@(kind)];
		TGTestExpectTrue(&outcome, kind != TDUpdateKindUnknown,
				"every listed update type name is a schema update kind");
		TGTestExpectTrue(&outcome, expected != TGUpdateGroupNone && expected != TGUpdateGroupIgnored,
				"every listed update kind is one that dispatch consumes");

		__block NSInteger dispatches = 0;
		__block TGUpdateGroup dispatched = TGUpdateGroupNone;
		TGUpdateSetDispatchProbe(^(TGUpdateGroup group) {
			dispatches++;
			dispatched = group;
		});
		[TGDecodeFault clear];
		BOOL raised = NO;
		@try {
			[client handleUpdate:TDFixtureJSON(typeName, overrides[typeName] ?: @{})];
		} @catch (NSException *exception) {
			raised = YES;
			NSLog(@"update dispatch: %@ raised %@", typeName, exception.reason);
		}
		TGUpdateSetDispatchProbe(nil);

		NSUInteger faults = 0;
		NSMutableArray<NSString *> *reasons = [NSMutableArray array];
		for (TGDecodeFaultRecord *record in [TGDecodeFault recentFaults]) {
			faults += record.count;
			[reasons addObject:record.reason];
		}
		if (faults || dispatches != 1 || dispatched != expected)
			NSLog(@"update dispatch: %@ faults=%lu dispatches=%ld group=%ld expected=%ld reasons=%@", typeName,
				(unsigned long)faults, (long)dispatches, (long)dispatched, (long)expected, reasons);
		TGTestExpectTrue(&outcome, !raised || [TGUpdateDispatchHostUnlinked() containsObject:typeName],
				"a valid update of every consumed kind is handled without raising");
		TGTestExpectTrue(&outcome, faults == 0,
				"a valid update of every consumed kind decodes without a decode fault");
		TGTestExpectTrue(&outcome, dispatches == 1,
				"a valid update of every consumed kind reaches dispatch exactly once");
		TGTestExpectTrue(&outcome, dispatched == expected,
				"dispatch receives the group the route assigns to the update's kind");
	}

	for (NSInteger kind = TDUpdateKindUnknown + 1; kind <= TDUpdateKindUpdateWebBrowserSettings; kind++) {
		TGUpdateGroup group = TGUpdateGroupForKind((TDUpdateKind)kind);
		if (group == TGUpdateGroupNone || group == TGUpdateGroupIgnored)
			continue;
		TGTestExpectTrue(&outcome, [covered containsObject:@(kind)],
				"every schema update kind that dispatch consumes is in the fixture list");
	}

	return outcome;
}

TGTestOutcome TGUpdateDispatchAnimatedEmojiWithoutStickerReportsFaultAndPostsNothing(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGClient *client = TGReplayNewClient();
	__block NSInteger clicks = 0;
	id token = [[NSNotificationCenter defaultCenter] addObserverForName:TGAnimatedEmojiClickedNotification
		object:nil
		queue:nil
		usingBlock:^(NSNotification *note) {
			clicks++;
		}];
	[TGDecodeFault clear];
	[client handleUpdate:TDFixtureJSON(@"updateAnimatedEmojiMessageClicked", @{})];
	[[NSNotificationCenter defaultCenter] removeObserver:token];

	NSArray<TGDecodeFaultRecord *> *faults = [TGDecodeFault recentFaults];
	TGTestExpectEqualInteger(&outcome, faults.count, 1,
			"a click without a sticker file reports exactly one decode fault");
	TGTestExpectTrue(&outcome, [faults.firstObject.reason isEqualToString:@"animated emoji click carries no sticker file"],
			"the decode fault names the missing sticker file");
	TGTestExpectEqualInteger(&outcome, clicks, 0,
			"a click without a sticker file posts no animated emoji click, so no file id 0 reaches the screen");
	return outcome;
}
