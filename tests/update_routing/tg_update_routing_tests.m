#import "tg_update_routing_tests.h"
#import "TDFixtures.h"
#import <Foundation/Foundation.h>
#import "TGUpdateRoute.h"
#import "TGAuthorizationRoute.h"
#import "TGSavedMessagesRoute.h"
#import "TDRegistry.h"
#import "TDUpdate.h"
#import "TDError.h"
#import "TDUser.h"

typedef struct {
	const char *type;
	TGUpdateGroup group;
} TGUpdateRouteExpectation;

static const TGUpdateRouteExpectation kTGUpdateRouteExpectations[] = {
	{"updateAuthorizationState", TGUpdateGroupAuthorizationState},
	{"updateNewMessage", TGUpdateGroupNewMessage},
	{"updateMessageSendSucceeded", TGUpdateGroupMessageSendResult},
	{"updateMessageSendFailed", TGUpdateGroupMessageSendResult},
	{"updateMessageContent", TGUpdateGroupMessageContent},
	{"updateMessageEdited", TGUpdateGroupMessageContent},
	{"updateMessageIsPinned", TGUpdateGroupMessageIsPinned},
	{"updateMessageInteractionInfo", TGUpdateGroupMessageInteractionInfo},
	{"updateMessageContentOpened", TGUpdateGroupMessageContent},
	{"updateMessageMentionRead", TGUpdateGroupUnreadMentions},
	{"updateMessageUnreadReactions", TGUpdateGroupUnreadReactions},
	{"updateMessageFactCheck", TGUpdateGroupMessageContent},
	{"updateMessageSuggestedPostInfo", TGUpdateGroupMessageContent},
	{"updateNewChat", TGUpdateGroupNewChat},
	{"updateChatTitle", TGUpdateGroupChatState},
	{"updateChatPhoto", TGUpdateGroupChatState},
	{"updateChatPermissions", TGUpdateGroupChatPermissions},
	{"updateChatLastMessage", TGUpdateGroupChatState},
	{"updateChatPosition", TGUpdateGroupChatState},
	{"updateChatReadInbox", TGUpdateGroupNotifyingChatState},
	{"updateChatReadOutbox", TGUpdateGroupChatState},
	{"updateChatActionBar", TGUpdateGroupChatActionBar},
	{"updateChatDraftMessage", TGUpdateGroupChatState},
	{"updateChatEmojiStatus", TGUpdateGroupChatState},
	{"updateChatMessageSender", TGUpdateGroupChatMessageSender},
	{"updateChatMessageAutoDeleteTime", TGUpdateGroupMessageAutoDeleteTime},
	{"updateChatNotificationSettings", TGUpdateGroupNotifyingChatState},
	{"updateChatPendingJoinRequests", TGUpdateGroupPendingJoinRequests},
	{"updateChatBackground", TGUpdateGroupChatBackground},
	{"updateChatTheme", TGUpdateGroupChatTheme},
	{"updateChatUnreadMentionCount", TGUpdateGroupUnreadMentions},
	{"updateChatUnreadReactionCount", TGUpdateGroupUnreadReactions},
	{"updateChatVideoChat", TGUpdateGroupChatState},
	{"updateChatHasProtectedContent", TGUpdateGroupChatHasProtectedContent},
	{"updateChatIsTranslatable", TGUpdateGroupChatState},
	{"updateChatIsMarkedAsUnread", TGUpdateGroupChatState},
	{"updateChatBlockList", TGUpdateGroupBlockList},
	{"updateChatHasScheduledMessages", TGUpdateGroupChatHasScheduledMessages},
	{"updateChatFolders", TGUpdateGroupChatFolders},
	{"updateChatOnlineMemberCount", TGUpdateGroupOnlineMemberCount},
	{"updateSavedMessagesTopic", TGUpdateGroupSavedMessages},
	{"updateSavedMessagesTopicCount", TGUpdateGroupSavedMessages},
	{"updateDirectMessagesChatTopic", TGUpdateGroupDirectMessagesChatTopic},
	{"updateQuickReplyShortcut", TGUpdateGroupQuickReplyShortcut},
	{"updateQuickReplyShortcutDeleted", TGUpdateGroupQuickReplyShortcut},
	{"updateQuickReplyShortcuts", TGUpdateGroupQuickReplyShortcut},
	{"updateQuickReplyShortcutMessages", TGUpdateGroupQuickReplyShortcut},
	{"updateForumTopicInfo", TGUpdateGroupForumTopicInfo},
	{"updateForumTopic", TGUpdateGroupForumTopic},
	{"updateScopeNotificationSettings", TGUpdateGroupNotifyingScopeSettings},
	{"updateReactionNotificationSettings", TGUpdateGroupReactionNotificationSettings},
	{"updateNotification", TGUpdateGroupNotification},
	{"updateNotificationGroup", TGUpdateGroupNotification},
	{"updateActiveNotifications", TGUpdateGroupNotification},
	{"updateHavePendingNotifications", TGUpdateGroupNotification},
	{"updateDeleteMessages", TGUpdateGroupDeleteMessages},
	{"updateChatAction", TGUpdateGroupChatAction},
	{"updateUserStatus", TGUpdateGroupUserStatus},
	{"updateUser", TGUpdateGroupUser},
	{"updateBasicGroup", TGUpdateGroupBasicGroup},
	{"updateSupergroup", TGUpdateGroupSupergroup},
	{"updateSecretChat", TGUpdateGroupSecretChat},
	{"updateUserFullInfo", TGUpdateGroupUserFullInfo},
	{"updateSupergroupFullInfo", TGUpdateGroupSupergroupFullInfo},
	{"updateServiceNotification", TGUpdateGroupServiceNotification},
	{"updateFile", TGUpdateGroupFile},
	{"updateFileDownloads", TGUpdateGroupFileDownloads},
	{"updateFileAddedToDownloads", TGUpdateGroupFileDownloads},
	{"updateFileRemovedFromDownloads", TGUpdateGroupFileDownloads},
	{"updateCall", TGUpdateGroupCall},
	{"updateGroupCall", TGUpdateGroupGroupCall},
	{"updateGroupCallParticipant", TGUpdateGroupGroupCallParticipant},
	{"updateNewCallSignalingData", TGUpdateGroupCallSignalingData},
	{"updateUnreadMessageCount", TGUpdateGroupNotifyingUnreadMessageCount},
	{"updateUnreadChatCount", TGUpdateGroupUnreadChatCount},
	{"updateStory", TGUpdateGroupStory},
	{"updateStoryDeleted", TGUpdateGroupStory},
	{"updateStoryPostSucceeded", TGUpdateGroupStory},
	{"updateStoryPostFailed", TGUpdateGroupStory},
	{"updateChatActiveStories", TGUpdateGroupStory},
	{"updateStoryListChatCount", TGUpdateGroupStory},
	{"updateStoryStealthMode", TGUpdateGroupStory},
	{"updateOption", TGUpdateGroupOption},
	{"updateInstalledStickerSets", TGUpdateGroupInstalledStickerSets},
	{"updateTrendingStickerSets", TGUpdateGroupTrendingStickerSets},
	{"updateRecentStickers", TGUpdateGroupRecentStickers},
	{"updateFavoriteStickers", TGUpdateGroupFavoriteStickers},
	{"updateSavedAnimations", TGUpdateGroupSavedAnimations},
	{"updateDefaultBackground", TGUpdateGroupDefaultBackground},
	{"updateEmojiChatThemes", TGUpdateGroupEmojiChatThemes},
	{"updateAccentColors", TGUpdateGroupAccentColors},
	{"updateProfileAccentColors", TGUpdateGroupProfileAccentColors},
	{"updateWebBrowserSettings", TGUpdateGroupWebBrowserSettings},
	{"updateConnectionState", TGUpdateGroupConnectionState},
	{"updateFreezeState", TGUpdateGroupFreezeState},
	{"updateAgeVerificationParameters", TGUpdateGroupAgeVerificationParameters},
	{"updateTermsOfService", TGUpdateGroupTermsOfService},
	{"updateUnconfirmedSession", TGUpdateGroupUnconfirmedSession},
	{"updateAvailableMessageEffects", TGUpdateGroupAvailableMessageEffects},
	{"updateDefaultReactionType", TGUpdateGroupDefaultReactionType},
	{"updateDefaultPaidReactionType", TGUpdateGroupDefaultPaidReactionType},
	{"updateSavedMessagesTags", TGUpdateGroupSavedMessages},
	{"updateSpeechRecognitionTrial", TGUpdateGroupSpeechRecognitionTrial},
	{"updateAnimatedEmojiMessageClicked", TGUpdateGroupAnimatedEmojiMessageClicked},
	{"updateTextCompositionStyles", TGUpdateGroupTextCompositionStyles},
	{"updateContactCloseBirthdays", TGUpdateGroupContactCloseBirthdays},
	{"updateAutosaveSettings", TGUpdateGroupAutosaveSettings},
	{"updatePoll", TGUpdateGroupPoll},
	{"updateChatMember", TGUpdateGroupChatMember},
};

static BOOL TGUpdateRouteTableHasType(NSString *typeName) {
	size_t count = sizeof(kTGUpdateRouteExpectations) / sizeof(kTGUpdateRouteExpectations[0]);
	for (size_t i = 0; i < count; i++)
		if ([typeName isEqualToString:[NSString stringWithUTF8String:kTGUpdateRouteExpectations[i].type]])
			return YES;
	return NO;
}

TGTestOutcome TGUpdateRoutingTestEveryHandledUpdateRoutesToItsGroup(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	size_t count = sizeof(kTGUpdateRouteExpectations) / sizeof(kTGUpdateRouteExpectations[0]);
	for (size_t i = 0; i < count; i++) {
		const TGUpdateRouteExpectation *expected = &kTGUpdateRouteExpectations[i];
		TDUpdate *update = [TDUpdate objectWithJSON:@{@"@type" : [NSString stringWithUTF8String:expected->type]}];
		BOOL routed = update != nil && !update.isUnknown && TGUpdateGroupForKind(update.kind) == expected->group;
		if (!routed)
			fprintf(stdout, "       %s does not route to the group the old chain gave it\n", expected->type);
		TGTestExpectTrue(&outcome, routed, "every update the old chain handled must route to its group");
	}

	return outcome;
}

TGTestOutcome TGUpdateRoutingTestEveryOtherUpdateIsIgnored(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	for (NSString *typeName in TDAllTypeNames()) {
		Class cls = TDClassForTypeName(typeName);
		if (![cls isSubclassOfClass:TDUpdate.class] || cls == TDUpdate.class)
			continue;
		if (TGUpdateRouteTableHasType(typeName))
			continue;
		TDUpdate *update = [TDUpdate objectWithJSON:@{@"@type" : typeName}];
		BOOL ignored = update != nil && !update.isUnknown && TGUpdateGroupForKind(update.kind) == TGUpdateGroupIgnored;
		if (!ignored)
			fprintf(stdout, "       %s is not ignored\n", typeName.UTF8String);
		TGTestExpectTrue(&outcome, ignored, "every update the old chain never handled must route to Ignored");
	}

	return outcome;
}

TGTestOutcome TGUpdateRoutingTestUnknownUpdateRoutesToNone(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDUpdate *future = [TDUpdate objectWithJSON:@{@"@type" : @"updateNotInTheSchema", @"payload" : @1}];
	TGTestExpectTrue(&outcome, future != nil && future.isUnknown,
			"an update name the generated models do not know must decode as unknown");
	TGTestExpectEqualInteger(&outcome, TGUpdateGroupForKind(future.kind), TGUpdateGroupNone,
			"an unknown update must route to none, not to Ignored");
	TGTestExpectEqualInteger(&outcome, TGUpdateGroupForKind(TDUpdateKindUnknown), TGUpdateGroupNone,
			"the Unknown kind must route to none");

	return outcome;
}

TGTestOutcome TGUpdateRoutingTestResponsesAreNotRoutedAsUpdates(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *error = TDFixtureJSON(@"error", @{ @"code" : @400, @"message" : @"Bad Request"});
	NSDictionary *user = TDFixtureJSON(@"user", @{ @"id" : @1001, @"phone_number" : @"15550001"});

	TGTestExpectTrue(&outcome, [TDUpdate objectWithJSON:error] == nil,
			"an error object must not decode as an update, so it never reaches the router");
	TGTestExpectTrue(&outcome, [TDUpdate objectWithJSON:user] == nil,
			"a user object must not decode as an update, so it never reaches the router");
	TGTestExpectTrue(&outcome, [[TDObject objectWithJSON:error] isKindOfClass:TDError.class],
			"an error object must decode to TDError");
	TGTestExpectTrue(&outcome, [[TDObject objectWithJSON:user] isKindOfClass:TDUser.class],
			"a user object must decode to TDUser");

	return outcome;
}

TGTestOutcome TGUpdateRoutingTestEveryHandledTypeNameRoutesToItsGroupByName(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	size_t count = sizeof(kTGUpdateRouteExpectations) / sizeof(kTGUpdateRouteExpectations[0]);
	for (size_t i = 0; i < count; i++) {
		const TGUpdateRouteExpectation *expected = &kTGUpdateRouteExpectations[i];
		TDUpdateKind kind = TDUpdateKindForTypeName([NSString stringWithUTF8String:expected->type]);
		BOOL routed = kind != TDUpdateKindUnknown && TGUpdateGroupForKind(kind) == expected->group;
		if (!routed)
			fprintf(stdout, "       %s does not route to the group the old chain gave it by name\n", expected->type);
		TGTestExpectTrue(&outcome, routed, "every handled type name must route to its old-chain group without decoding");
	}

	return outcome;
}

static BOOL TGOldIsClosedAuthUpdate(NSDictionary *obj) {
	if (![obj[@"@type"] isEqualToString:@"updateAuthorizationState"])
		return NO;
	return [obj[@"authorization_state"][@"@type"]
		isEqualToString:@"authorizationStateClosed"];
}

static TGSavedMessagesUpdate TGOldSavedMessagesUpdate(NSString *type) {
	if ([type isEqualToString:@"updateSavedMessagesTopic"])
		return TGSavedMessagesUpdateTopic;
	if ([type isEqualToString:@"updateSavedMessagesTopicCount"])
		return TGSavedMessagesUpdateTopicCount;
	if ([type isEqualToString:@"updateSavedMessagesTags"])
		return TGSavedMessagesUpdateTags;
	return TGSavedMessagesUpdateNone;
}

TGTestOutcome TGUpdateRoutingTestClosedAuthUpdateAgreesWithStringsForEveryTypeName(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray<NSString *> *names = TDAllTypeNames();
	TGTestExpectTrue(&outcome, names.count > 1000, "the generated type table must cover the schema, not a stub of it");

	NSDictionary *closed = TDFixtureJSON(@"updateAuthorizationState", @{ @"authorization_state" : TDFixtureJSON(@"authorizationStateClosed", @{})});
	NSDictionary *ready = TDFixtureJSON(@"updateAuthorizationState", @{ @"authorization_state" : TDFixtureJSON(@"authorizationStateReady", @{})});
	TGTestExpectTrue(&outcome, TGIsClosedAuthUpdate(closed), "a closed authorization update must be recognised");
	TGTestExpectTrue(&outcome, !TGIsClosedAuthUpdate(ready), "a ready authorization update must not be recognised as closed");

	for (NSString *typeName in names) {
		NSDictionary *asUpdate = @{@"@type" : typeName, @"authorization_state" : TDFixtureJSON(@"authorizationStateClosed", @{})};
		NSDictionary *asState = TDFixtureJSON(@"updateAuthorizationState", @{ @"authorization_state" : @{@"@type" : typeName}});
		BOOL updateAgrees = TGIsClosedAuthUpdate(asUpdate) == TGOldIsClosedAuthUpdate(asUpdate);
		BOOL stateAgrees = TGIsClosedAuthUpdate(asState) == TGOldIsClosedAuthUpdate(asState);
		if (!updateAgrees || !stateAgrees)
			fprintf(stdout, "       %s disagrees with the old string condition\n", typeName.UTF8String);
		TGTestExpectTrue(&outcome, updateAgrees && stateAgrees, "the closed-auth check must agree with the old string condition for every type name");
	}

	return outcome;
}

TGTestOutcome TGUpdateRoutingTestSavedMessagesUpdateAgreesWithStringsForEveryTypeName(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSInteger handled = 0;
	for (NSString *typeName in TDAllTypeNames()) {
		TGSavedMessagesUpdate expected = TGOldSavedMessagesUpdate(typeName);
		TGSavedMessagesUpdate actual = TGSavedMessagesUpdateForTypeName(typeName);
		if (expected != TGSavedMessagesUpdateNone)
			handled++;
		if (expected != actual)
			fprintf(stdout, "       %s routes to %ld, the old string chain gave %ld\n", typeName.UTF8String, (long)actual, (long)expected);
		TGTestExpectTrue(&outcome, expected == actual, "the saved-messages route must agree with the old string chain for every type name");
	}
	TGTestExpectEqualInteger(&outcome, handled, 3, "exactly the three saved-messages updates must reach the saved-messages wrapper");

	return outcome;
}
