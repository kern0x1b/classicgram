#import "tg_chat_derivation_tests.h"
#import "TDFixtures.h"
#import "TDLib.h"
#import "TDObject+Decode.h"
#import "TGDecodeFault.h"
#import "../../src/Wire/Flatten/TGChatDerivation.h"
#import "TGStrings.h"

static TDChat *TGChatDerivationTestChat(NSString *type, NSDictionary *extra) {
	NSMutableDictionary *json = [TDFixtureJSON(@"chat", @{
		@"id" : @5,
		@"title" : @"Group",
		@"type" : @{@"@type" : type, @"supergroup_id" : @9, @"basic_group_id" : @9, @"is_channel" : @NO},
		@"positions" : @[],
	}) mutableCopy];
	[json addEntriesFromDictionary:extra];
	return [TDChat objectWithJSON:json];
}

TGTestOutcome TGChatDerivationTestKindsFollowTheChatType(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChat *group = TGChatDerivationTestChat(@"chatTypeSupergroup", @{});
	TGTestExpectTrue(&outcome, TGChatIsGroup(group) && !TGChatIsChannel(group) && !TGChatIsPrivate(group),
		"a supergroup that is not a channel must be a group");
	TGTestExpectEqualLongLong(&outcome, TGChatSupergroupId(group), 9,
		"a supergroup must report its supergroup id");
	TGTestExpectTrue(&outcome, TGChatNotificationScope(group) == TDNotificationSettingsScopeKindNotificationSettingsScopeGroupChats,
		"a group must use the groups notification scope");

	TDChat *channelType = [TDChat objectWithJSON:TDFixtureJSON(@"chat", @{
		@"id" : @6,
		@"title" : @"Channel",
		@"type" : TDFixtureJSON(@"chatTypeSupergroup", @{ @"supergroup_id" : @10, @"is_channel" : @YES}),
		@"positions" : @[],
	})];
	TGTestExpectTrue(&outcome, TGChatIsChannel(channelType),
		"a supergroup marked as channel must be a channel");
	TGTestExpectTrue(&outcome, TGChatNotificationScope(channelType) == TDNotificationSettingsScopeKindNotificationSettingsScopeChannelChats,
		"a channel must use the channels notification scope");

	TDChat *priv = TGChatDerivationTestChat(@"chatTypePrivate", @{});
	TGTestExpectTrue(&outcome, TGChatIsPrivate(priv) && !TGChatIsGroup(priv),
		"a private chat must be private and not a group");
	TGTestExpectTrue(&outcome, TGChatNotificationScope(priv) == TDNotificationSettingsScopeKindNotificationSettingsScopePrivateChats,
		"a private chat must use the private notification scope");

	TDChat *secret = TGChatDerivationTestChat(@"chatTypeSecret", @{});
	TGTestExpectTrue(&outcome, TGChatIsSecret(secret) && !TGChatIsGroup(secret),
		"a secret chat must be secret and not a group");

	TDChat *basic = TGChatDerivationTestChat(@"chatTypeBasicGroup", @{});
	TGTestExpectTrue(&outcome, TGChatIsGroup(basic) && TGChatBasicGroupId(basic) == 9,
		"a basic group must be a group and report its basic group id");

	return outcome;
}

TGTestOutcome TGChatDerivationTestSavedMessagesOverridesTitleAndPhoto(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChat *chat = TGChatDerivationTestChat(@"chatTypePrivate", @{@"photo" : TDFixtureJSON(@"chatPhotoInfo", @{
		@"small" : TDFixtureJSON(@"file", @{ @"id" : @77}),
	}),
	});
	TGTestExpectTrue(&outcome, [TGChatTitle(chat, 5) isEqualToString:TGStr_Settings_SavedMessages()],
		"the saved messages chat must read the saved messages title");
	TGTestExpectTrue(&outcome, [TGChatTitle(chat, 6) isEqualToString:@"Group"],
		"another chat must keep its own title");
	TGTestExpectTrue(&outcome, [TGChatTitle(chat, 0) isEqualToString:@"Group"],
		"without a saved chat id nothing is overridden");
	TGTestExpectTrue(&outcome, TGChatPhotoFileId(chat, 5) == nil,
		"the saved messages chat must have no photo file");
	TGTestExpectTrue(&outcome, [TGChatPhotoFileId(chat, 6) isEqualToNumber:@77],
		"another chat must keep its photo file");

	return outcome;
}

static TDChat *TGChatDerivationTestListedChat(long long identifier, long long mainOrder, long long archiveOrder) {
	NSMutableArray *positions = [NSMutableArray array];
	if (mainOrder)
		[positions addObject:TDFixtureJSON(@"chatPosition", @{
			@"list" : TDFixtureJSON(@"chatListMain", @{}), @"order" : @(mainOrder), @"is_pinned" : @NO})];
	if (archiveOrder)
		[positions addObject:TDFixtureJSON(@"chatPosition", @{
			@"list" : TDFixtureJSON(@"chatListArchive", @{}), @"order" : @(archiveOrder), @"is_pinned" : @NO})];
	return TGChatDerivationTestChat(@"chatTypePrivate", @{@"id" : @(identifier), @"positions" : positions});
}

TGTestOutcome TGChatDerivationTestSplitsAndSortsChatsByListOrder(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *chats = @[
		TGChatDerivationTestListedChat(1, 10, 0),
		TGChatDerivationTestListedChat(2, 3000000000000LL, 0),
		TGChatDerivationTestListedChat(3, 0, 5),
		TGChatDerivationTestListedChat(4, 100, 20),
		TGChatDerivationTestListedChat(5, 0, 0),
		TGChatDerivationTestListedChat(6, 20, 0),
	];
	NSMutableArray *main = [NSMutableArray array];
	NSMutableArray *archived = [NSMutableArray array];
	TGChatsSplitByList(chats, main, archived);

	NSArray *mainIds = [main valueForKey:@"identifier"];
	NSArray *archivedIds = [archived valueForKey:@"identifier"];
	NSArray *expectedMain = @[ @2, @6, @1 ];
	NSArray *expectedArchived = @[ @4, @3 ];
	TGTestExpectTrue(&outcome, [mainIds isEqualToArray:expectedMain],
		"the main list must hold its chats by descending order, 64 bits compared");
	TGTestExpectTrue(&outcome, [archivedIds isEqualToArray:expectedArchived],
		"an archived chat must go to the archive even with a main position, by archive order");

	TGChatsSplitByList(@[], main, archived);
	TGTestExpectEqualInteger(&outcome, main.count + archived.count, 5, "no chats must add nothing");

	return outcome;
}

TGTestOutcome TGChatDerivationTestOrderAndPinFollowTheChatList(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChat *chat = TGChatDerivationTestChat(@"chatTypePrivate", @{@"positions" : @[
		TDFixtureJSON(@"chatPosition", @{
			@"list" : TDFixtureJSON(@"chatListMain", @{}),
			@"order" : @100,
			@"is_pinned" : @YES}),
		TDFixtureJSON(@"chatPosition", @{
			@"list" : TDFixtureJSON(@"chatListArchive", @{}),
			@"order" : @7,
			@"is_pinned" : @NO}),
	],
	});
	TGTestExpectEqualLongLong(&outcome, TGChatMainListOrder(chat), 100,
		"the main list order must come from the main list position");
	TGTestExpectTrue(&outcome, TGChatIsPinnedInMain(chat),
		"the main list position must report its pin");
	TGTestExpectEqualLongLong(&outcome, TGChatArchiveListOrder(chat), 7,
		"the archive order must come from the archive position");
	TGTestExpectTrue(&outcome, !TGChatIsPinnedInArchive(chat),
		"the archive position must report its own pin");

	TDChat *none = TGChatDerivationTestChat(@"chatTypePrivate", @{});
	TGTestExpectEqualLongLong(&outcome, TGChatMainListOrder(none), 0,
		"a chat in no list must have order zero");
	TGTestExpectTrue(&outcome, !TGChatIsPinnedInMain(none),
		"a chat in no list must not be pinned");

	return outcome;
}

TGTestOutcome TGChatDerivationTestMuteUsesTheChatOrTheScopeDefault(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChat *useDefault = TGChatDerivationTestChat(@"chatTypeSupergroup", @{@"notification_settings" : TDFixtureJSON(@"chatNotificationSettings", @{
		@"use_default_mute_for" : @YES,
		@"mute_for" : @0,
	}),
	});
	TGTestExpectTrue(&outcome, TGChatIsMuted(useDefault, 60),
		"a chat on the default must follow a muted scope default");
	TGTestExpectTrue(&outcome, !TGChatIsMuted(useDefault, 0),
		"a chat on the default must follow an unmuted scope default");

	TDChat *own = TGChatDerivationTestChat(@"chatTypeSupergroup", @{@"notification_settings" : TDFixtureJSON(@"chatNotificationSettings", @{
		@"use_default_mute_for" : @NO,
		@"mute_for" : @30,
	}),
	});
	TGTestExpectTrue(&outcome, TGChatIsMuted(own, 0),
		"a chat with its own mute must be muted whatever the scope default");

	TDChat *unmuted = TGChatDerivationTestChat(@"chatTypeSupergroup", @{@"notification_settings" : TDFixtureJSON(@"chatNotificationSettings", @{
		@"use_default_mute_for" : @NO,
		@"mute_for" : @0,
	}),
	});
	TGTestExpectTrue(&outcome, !TGChatIsMuted(unmuted, 60),
		"a chat with its own zero mute must not be muted whatever the scope default");

	return outcome;
}

TGTestOutcome TGChatDerivationTestPhotoAndDraftAreRead(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChat *chat = TGChatDerivationTestChat(@"chatTypePrivate", @{@"photo" : TDFixtureJSON(@"chatPhotoInfo", @{
		@"small" : TDFixtureJSON(@"file", @{
			@"id" : @77,
			@"remote" : TDFixtureJSON(@"remoteFile", @{ @"unique_id" : @"abc"}),
		}),
	}),
		@"draft_message" : TDFixtureJSON(@"draftMessage", @{
			@"content" : TDFixtureJSON(@"draftMessageContentText", @{
				@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"hello"}),
			}),
		}),
	});
	TGTestExpectTrue(&outcome, [TGChatPhotoKey(chat) isEqualToString:@"abc"],
		"the photo key must be the remote unique id of the small photo");
	TGTestExpectTrue(&outcome, [TGChatDraftText(chat) isEqualToString:@"hello"],
		"the draft text must be the text of a text draft");

	TDChat *plain = TGChatDerivationTestChat(@"chatTypePrivate", @{});
	TGTestExpectTrue(&outcome, TGChatPhotoKey(plain) == nil && TGChatPhotoFileId(plain, 0) == nil,
		"a chat without a photo must have no photo key or file");
	TGTestExpectTrue(&outcome, [TGChatDraftText(plain) isEqualToString:@""],
		"a chat without a draft must have an empty draft text");

	return outcome;
}

TGTestOutcome TGChatDerivationTestNewChatUpdateYieldsTypedChat(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *update = TDFixtureJSON(@"updateNewChat", @{
		@"chat" : TDFixtureJSON(@"chat", @{
			@"id" : @77,
			@"title" : @"Fresh",
			@"type" : TDFixtureJSON(@"chatTypeBasicGroup", @{ @"basic_group_id" : @3}),
			@"positions" : @[],
		}),
	});
	TDChat *chat = [TDUpdateNewChat decodeJSON:update source:TGDecodeSourceUpdate].chat;
	TGTestExpectTrue(&outcome, [chat isKindOfClass:TDChat.class],
		"a new chat from updateNewChat must arrive as a typed TDChat, not a dictionary");
	TGTestExpectTrue(&outcome, chat.identifier == 77 && [chat.title isEqualToString:@"Fresh"],
		"the typed chat must keep the id and title of the update");
	TGTestExpectTrue(&outcome, TGChatBasicGroupId(chat) == 3,
		"the typed chat must keep its basic group");
	TGTestExpectTrue(&outcome, [TDUpdateNewChat decodeJSON:TDFixtureJSON(@"updateNewChat", @{}) source:TGDecodeSourceUpdate].chat == nil,
		"an update without a chat must yield no chat");

	return outcome;
}
