#import "tg_demo_session.h"
#import "tg_demo_store.h"

static NSDictionary *TGDemoOK(void) {
	return @{@"@type": @"ok"};
}

static NSDictionary *TGDemoNotFound(NSString *what) {
	return TGDemoError(404, [NSString stringWithFormat:@"%@ not found", what]);
}

static NSDictionary *TGDemoFileAnswer(TGDemoSession *session, NSDictionary *request) {
	NSDictionary *file = [session.store fileWithID:request[@"file_id"]];
	return file ? file : TGDemoNotFound(@"File");
}

NSDictionary<NSString *, TGDemoHandler> *TGDemoHandlers(void) {
	static NSDictionary<NSString *, TGDemoHandler> *handlers;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		handlers = @{
			@"setTdlibParameters": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				session.store.authorized = YES;
				for (NSDictionary *update in session.store.optionUpdates)
					[session enqueue:update];
				[session enqueue:@{@"@type": @"updateConnectionState", @"state": @{@"@type": @"connectionStateReady"}}];
				[session enqueue:@{@"@type": @"updateAuthorizationState", @"authorization_state": @{@"@type": @"authorizationStateReady"}}];
				return TGDemoOK();
			},
			@"getAuthorizationState": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSString *state = session.store.authorized ? @"authorizationStateReady" : @"authorizationStateWaitTdlibParameters";
				return @{@"@type": state};
			},
			@"setOption": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				[session.store setOption:request[@"value"] named:request[@"name"]];
				return TGDemoOK();
			},
			@"getOption": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSDictionary *value = [session.store optionNamed:request[@"name"]];
				if (!value)
					return TGDemoError(501, [NSString stringWithFormat:@"demo: option %@ is not mocked", request[@"name"]]);
				return value;
			},
			@"getMe": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				return [session.store userWithID:session.store.accountID];
			},
			@"getUser": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSDictionary *user = [session.store userWithID:request[@"user_id"]];
				return user ? user : TGDemoNotFound(@"User");
			},
			@"loadChats": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSArray<NSDictionary *> *updates = [session.store announceChatsInList:request[@"chat_list"] limit:[request[@"limit"] integerValue]];
				if (updates.count == 0)
					return TGDemoNotFound(@"Chat list");
				for (NSDictionary *update in updates)
					[session enqueue:update];
				return TGDemoOK();
			},
			@"getChats": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSArray<NSNumber *> *ids = [session.store announcedChatIDsInList:request[@"chat_list"] limit:[request[@"limit"] integerValue]];
				return @{@"@type": @"chats", @"total_count": @(ids.count), @"chat_ids": ids};
			},
			@"getChat": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSDictionary *chat = [session.store chatWithID:request[@"chat_id"]];
				return chat ? chat : TGDemoNotFound(@"Chat");
			},
			@"getScopeNotificationSettings": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				return [session.store scopeSettingsForScope:request[@"scope"]];
			},
			@"getAutosaveSettings": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				return session.store.autosaveSettings;
			},
			@"optimizeStorage": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				return session.store.storageStatistics;
			},
			@"getChatHistory": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSNumber *chatID = request[@"chat_id"];
				if (![session.store chatWithID:chatID])
					return TGDemoNotFound(@"Chat");
				NSArray<NSDictionary *> *history = [session.store historyInChat:chatID fromMessageID:[request[@"from_message_id"] longLongValue] offset:[request[@"offset"] longLongValue] limit:[request[@"limit"] integerValue]];
				return @{@"@type": @"messages", @"total_count": @([session.store messageCountInChat:chatID]), @"messages": history};
			},
			@"getMessage": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSDictionary *message = [session.store messageWithID:request[@"message_id"] inChat:request[@"chat_id"]];
				return message ? message : TGDemoNotFound(@"Message");
			},
			@"viewMessages": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSNumber *chatID = request[@"chat_id"];
				if (![session.store chatWithID:chatID])
					return TGDemoNotFound(@"Chat");
				[session enqueue:[session.store markChatReadInbox:chatID]];
				return TGDemoOK();
			},
			@"openChat": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				if (![session.store chatWithID:request[@"chat_id"]])
					return TGDemoNotFound(@"Chat");
				return TGDemoOK();
			},
			@"closeChat": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				if (![session.store chatWithID:request[@"chat_id"]])
					return TGDemoNotFound(@"Chat");
				return TGDemoOK();
			},
			@"sendChatAction": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				if (![session.store chatWithID:request[@"chat_id"]])
					return TGDemoNotFound(@"Chat");
				return TGDemoOK();
			},
			@"sendMessage": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSNumber *chatID = request[@"chat_id"];
				NSDictionary *input = request[@"input_message_content"];
				if (![input[@"@type"] isEqualToString:@"inputMessageText"])
					return nil;
				if (![session.store chatWithID:chatID])
					return TGDemoNotFound(@"Chat");
				NSDictionary *sent = [session.store appendTextMessage:input[@"text"][@"text"] toChat:chatID date:(NSInteger)[[NSDate date] timeIntervalSince1970]];
				if (!sent)
					return nil;
				NSMutableDictionary *pending = [sent mutableCopy];
				pending[@"sending_state"] = @{@"@type": @"messageSendingStatePending", @"sending_id": @0};
				[session enqueue:@{@"@type": @"updateNewMessage", @"message": pending}];
				[session enqueueAfterAnswer:@{@"@type": @"updateMessageSendSucceeded", @"message": sent, @"old_message_id": sent[@"id"]}];
				[session enqueueAfterAnswer:@{@"@type": @"updateChatLastMessage", @"chat_id": chatID, @"last_message": sent, @"positions": [session.store positionsOfChat:chatID]}];
				return pending;
			},
			@"getUserFullInfo": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSDictionary *info = [session.store fullInfoOfUser:request[@"user_id"]];
				return info ? info : TGDemoNotFound(@"User");
			},
			@"getUserProfilePhotos": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				if (![session.store userWithID:request[@"user_id"]])
					return TGDemoNotFound(@"User");
				return @{@"@type": @"chatPhotos", @"total_count": @0, @"photos": @[]};
			},
			@"getContacts": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSArray<NSNumber *> *ids = [session.store contactIDs];
				return @{@"@type": @"users", @"total_count": @(ids.count), @"user_ids": ids};
			},
			@"searchUserByPhoneNumber": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSDictionary *user = [session.store userWithPhoneNumber:request[@"phone_number"]];
				return user ? user : TGDemoNotFound(@"User");
			},
			@"createPrivateChat": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSDictionary *chat = [session.store privateChatWithUserID:request[@"user_id"]];
				return chat ? chat : TGDemoNotFound(@"Chat");
			},
			@"checkChatUsername": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				return @{@"@type": @"checkChatUsernameResultOk"};
			},
			@"setName": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSDictionary *user = [session.store renameAccountFirstName:request[@"first_name"] lastName:request[@"last_name"]];
				[session enqueue:@{@"@type": @"updateUser", @"user": user}];
				return TGDemoOK();
			},
			@"setBio": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSDictionary *info = [session.store setAccountBio:request[@"bio"]];
				if (!info)
					return nil;
				[session enqueue:@{@"@type": @"updateUserFullInfo", @"user_id": session.store.accountID, @"user_full_info": info}];
				return TGDemoOK();
			},
			@"setUsername": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSDictionary *user = [session.store setAccountUsername:request[@"username"]];
				[session enqueue:@{@"@type": @"updateUser", @"user": user}];
				return TGDemoOK();
			},
			@"getActiveSessions": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				return @{@"@type": @"sessions", @"sessions": session.store.sessions, @"inactive_session_ttl_days": @180};
			},
			@"terminateSession": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				[session.store terminateSessionWithID:request[@"session_id"]];
				return TGDemoOK();
			},
			@"getAccountTtl": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				return [session.store accountObjectOfType:@"accountTtl"];
			},
			@"setAccountTtl": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				[session.store setAccountObject:request[@"ttl"]];
				return TGDemoOK();
			},
			@"getUserPrivacySettingRules": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				return [session.store privacyRulesForSetting:request[@"setting"]];
			},
			@"setUserPrivacySettingRules": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				[session.store setPrivacyRules:request[@"rules"] forSetting:request[@"setting"]];
				return TGDemoOK();
			},
			@"getBlockedMessageSenders": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				return @{@"@type": @"messageSenders", @"total_count": @0, @"senders": @[]};
			},
			@"getPasswordState": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				return [session.store accountObjectOfType:@"passwordState"];
			},
			@"getStorageStatistics": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				return session.store.storageStatistics;
			},
			@"getNetworkStatistics": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				return [session.store accountObjectOfType:@"networkStatistics"];
			},
			@"getAutoDownloadSettingsPresets": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				return [session.store accountObjectOfType:@"autoDownloadSettingsPresets"];
			},
			@"getPremiumState": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				return [session.store accountObjectOfType:@"premiumState"];
			},
			@"getCountryCode": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				return [session.store accountObjectOfType:@"text"];
			},
			@"getProxies": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				return [session.store accountObjectOfType:@"addedProxies"];
			},
			@"getFile": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				return TGDemoFileAnswer(session, request);
			},
			@"downloadFile": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				return TGDemoFileAnswer(session, request);
			},
			@"cancelDownloadFile": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				return TGDemoOK();
			},
			@"getInstalledStickerSets": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSArray<NSDictionary *> *sets = [session.store stickerSetsOfType:request[@"sticker_type"][@"@type"]];
				return @{@"@type": @"stickerSets", @"total_count": @(sets.count), @"sets": sets};
			},
			@"getRecentStickers": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				return @{@"@type": @"stickers", @"stickers": @[]};
			},
			@"getFavoriteStickers": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				return @{@"@type": @"stickers", @"stickers": @[]};
			},
			@"getGreetingStickers": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				return @{@"@type": @"stickers", @"stickers": @[]};
			},
			@"getSavedAnimations": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				return @{@"@type": @"animations", @"animations": @[]};
			},
			@"close": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				[session enqueueAfterAnswer:@{@"@type": @"updateAuthorizationState", @"authorization_state": @{@"@type": @"authorizationStateClosed"}}];
				return TGDemoOK();
			},
		};
	});
	return handlers;
}
