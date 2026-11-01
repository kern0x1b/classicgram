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

static void TGDemoEnqueueAll(TGDemoSession *session, NSArray<NSDictionary *> *updates) {
	for (NSDictionary *update in updates)
		[session enqueue:update];
}

static NSInteger TGDemoNow(void) {
	return (NSInteger)[[NSDate date] timeIntervalSince1970];
}

static NSString *TGDemoQueryValue(id value) {
	NSString *text = [NSString stringWithFormat:@"%@", value ?: @""];
	NSMutableString *escaped = [NSMutableString string];
	for (const char *cursor = text.UTF8String; *cursor; cursor++) {
		unsigned char byte = (unsigned char)*cursor;
		BOOL plain = (byte >= '0' && byte <= '9') || (byte >= 'a' && byte <= 'z') || (byte >= 'A' && byte <= 'Z') || byte == '-' || byte == '.' || byte == '_' || byte == '~';
		if (plain)
			[escaped appendFormat:@"%c", byte];
		else
			[escaped appendFormat:@"%%%02X", byte];
	}
	return escaped;
}

static NSDictionary *TGDemoInternalLinkAnswer(NSDictionary *request) {
	NSDictionary *type = request[@"type"];
	NSString *kind = type[@"@type"];
	BOOL isHTTP = [request[@"is_http"] boolValue];
	if ([kind isEqualToString:@"internalLinkTypePublicChat"]) {
		NSString *name = TGDemoQueryValue(type[@"chat_username"]);
		NSString *url = isHTTP ? [NSString stringWithFormat:@"https://t.me/%@", name] : [NSString stringWithFormat:@"tg://resolve?domain=%@", name];
		return @{@"@type": @"httpUrl", @"url": url};
	}
	if ([kind isEqualToString:@"internalLinkTypeProxy"]) {
		NSDictionary *proxy = type[@"proxy"];
		NSDictionary *proxyType = proxy[@"type"];
		NSString *proxyKind = proxyType[@"@type"];
		NSString *server = [NSString stringWithFormat:@"server=%@&port=%@", TGDemoQueryValue(proxy[@"server"]), TGDemoQueryValue(proxy[@"port"])];
		NSString *path = nil;
		NSString *query = nil;
		if ([proxyKind isEqualToString:@"proxyTypeMtproto"]) {
			path = @"proxy";
			query = [NSString stringWithFormat:@"%@&secret=%@", server, TGDemoQueryValue(proxyType[@"secret"])];
		} else if ([proxyKind isEqualToString:@"proxyTypeSocks5"]) {
			path = @"socks";
			query = [NSString stringWithFormat:@"%@&user=%@&pass=%@", server, TGDemoQueryValue(proxyType[@"username"]), TGDemoQueryValue(proxyType[@"password"])];
		} else {
			return TGDemoError(501, [NSString stringWithFormat:@"demo: proxy type %@ is not mocked", proxyKind]);
		}
		NSString *url = isHTTP ? [NSString stringWithFormat:@"https://t.me/%@?%@", path, query] : [NSString stringWithFormat:@"tg://%@?%@", path, query];
		return @{@"@type": @"httpUrl", @"url": url};
	}
	return TGDemoError(501, [NSString stringWithFormat:@"demo: internal link type %@ is not mocked", kind]);
}

static NSArray<NSDictionary *> *TGDemoPage(NSArray<NSDictionary *> *found, id limit) {
	NSUInteger count = MIN((NSUInteger)[limit integerValue], found.count);
	return [found subarrayWithRange:NSMakeRange(0, count)];
}

static NSDictionary *TGDemoFoundChatMessages(NSArray<NSDictionary *> *found, id limit) {
	NSArray<NSDictionary *> *page = TGDemoPage(found, limit);
	NSNumber *next = page.count < found.count ? page.lastObject[@"id"] : @0;
	return @{@"@type": @"foundChatMessages", @"total_count": @(found.count), @"messages": page, @"next_from_message_id": next};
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
				TGDemoEnqueueAll(session, updates);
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
			@"loadSavedMessagesTopics": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSArray<NSDictionary *> *updates = [session.store announceSavedTopicsWithLimit:[request[@"limit"] integerValue]];
				if (updates.count == 0)
					return TGDemoNotFound(@"Saved Messages topics");
				TGDemoEnqueueAll(session, updates);
				return TGDemoOK();
			},
			@"getSavedMessagesTopicHistory": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSArray<NSDictionary *> *history = [session.store historyInSavedTopic:request[@"saved_messages_topic_id"] fromMessageID:[request[@"from_message_id"] longLongValue] offset:[request[@"offset"] longLongValue] limit:[request[@"limit"] integerValue]];
				return @{@"@type": @"messages", @"total_count": @([session.store messageCountInSavedTopic:request[@"saved_messages_topic_id"]]), @"messages": history};
			},
			@"loadActiveStories": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				return TGDemoNotFound(@"Active stories");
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
			@"toggleChatIsMarkedAsUnread": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				if (![session.store chatWithID:request[@"chat_id"]])
					return TGDemoNotFound(@"Chat");
				[session enqueue:[session.store setMarkedAsUnread:[request[@"is_marked_as_unread"] boolValue] inChat:request[@"chat_id"]]];
				return TGDemoOK();
			},
			@"toggleChatIsPinned": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				if (![session.store chatWithID:request[@"chat_id"]])
					return TGDemoNotFound(@"Chat");
				NSDictionary *update = [session.store setChatPinned:[request[@"is_pinned"] boolValue] inList:request[@"chat_list"] chat:request[@"chat_id"]];
				if (!update)
					return TGDemoError(400, @"Chat is not in this list");
				[session enqueue:update];
				return TGDemoOK();
			},
			@"addChatToList": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				if (![session.store chatWithID:request[@"chat_id"]])
					return TGDemoNotFound(@"Chat");
				TGDemoEnqueueAll(session, [session.store moveChat:request[@"chat_id"] toList:request[@"chat_list"]]);
				return TGDemoOK();
			},
			@"readChatList": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				TGDemoEnqueueAll(session, [session.store markListRead:request[@"chat_list"]]);
				return TGDemoOK();
			},
			@"openChat": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				if (![session.store chatWithID:request[@"chat_id"]])
					return TGDemoNotFound(@"Chat");
				TGDemoEnqueueAll(session, [session.store typingUpdatesForChat:request[@"chat_id"]]);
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
				NSDictionary *sent = [session.store appendTextMessage:input[@"text"][@"text"] toChat:chatID date:TGDemoNow()];
				if (!sent)
					return nil;
				NSMutableDictionary *pending = [sent mutableCopy];
				pending[@"sending_state"] = @{@"@type": @"messageSendingStatePending", @"sending_id": @0};
				[session enqueue:@{@"@type": @"updateNewMessage", @"message": pending}];
				[session enqueueAfterAnswer:@{@"@type": @"updateMessageSendSucceeded", @"message": sent, @"old_message_id": sent[@"id"]}];
				[session enqueueAfterAnswer:@{@"@type": @"updateChatLastMessage", @"chat_id": chatID, @"last_message": sent, @"positions": [session.store positionsOfChat:chatID]}];
				return pending;
			},
			@"editMessageText": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSDictionary *input = request[@"input_message_content"];
				if (![input[@"@type"] isEqualToString:@"inputMessageText"] || !input[@"text"][@"text"])
					return nil;
				NSArray<NSDictionary *> *updates = [session.store editMessage:request[@"message_id"] inChat:request[@"chat_id"] text:input[@"text"][@"text"] date:TGDemoNow()];
				if (!updates)
					return TGDemoError(400, @"Message can't be edited");
				TGDemoEnqueueAll(session, updates);
				return [session.store messageWithID:request[@"message_id"] inChat:request[@"chat_id"]];
			},
			@"forwardMessages": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSNumber *chatID = request[@"chat_id"];
				if (![session.store chatWithID:chatID] || ![session.store chatWithID:request[@"from_chat_id"]])
					return TGDemoNotFound(@"Chat");
				NSArray<NSMutableDictionary *> *copies = [session.store forwardMessages:request[@"message_ids"] fromChat:request[@"from_chat_id"] toChat:chatID date:TGDemoNow()];
				for (NSDictionary *copy in copies)
					[session enqueue:@{@"@type": @"updateNewMessage", @"message": copy}];
				if (copies.count > 0)
					[session enqueue:@{@"@type": @"updateChatLastMessage", @"chat_id": chatID, @"last_message": copies.lastObject, @"positions": [session.store positionsOfChat:chatID]}];
				return @{@"@type": @"messages", @"total_count": @(copies.count), @"messages": copies};
			},
			@"deleteMessages": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				if (![session.store chatWithID:request[@"chat_id"]])
					return TGDemoNotFound(@"Chat");
				TGDemoEnqueueAll(session, [session.store deleteMessages:request[@"message_ids"] inChat:request[@"chat_id"]]);
				return TGDemoOK();
			},
			@"getChatPinnedMessage": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSDictionary *message = [session.store pinnedMessageInChat:request[@"chat_id"]];
				return message ? message : TGDemoNotFound(@"Message");
			},
			@"pinChatMessage": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSArray<NSDictionary *> *updates = [session.store setPinned:YES message:request[@"message_id"] inChat:request[@"chat_id"]];
				if (!updates)
					return TGDemoNotFound(@"Message");
				TGDemoEnqueueAll(session, updates);
				return TGDemoOK();
			},
			@"unpinChatMessage": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSArray<NSDictionary *> *updates = [session.store setPinned:NO message:request[@"message_id"] inChat:request[@"chat_id"]];
				if (!updates)
					return TGDemoNotFound(@"Message");
				TGDemoEnqueueAll(session, updates);
				return TGDemoOK();
			},
			@"unpinAllChatMessages": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				if (![session.store chatWithID:request[@"chat_id"]])
					return TGDemoNotFound(@"Chat");
				TGDemoEnqueueAll(session, [session.store unpinAllInChat:request[@"chat_id"]]);
				return TGDemoOK();
			},
			@"searchChatMessages": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				if (![session.store chatWithID:request[@"chat_id"]])
					return TGDemoNotFound(@"Chat");
				BOOL pinned = [request[@"filter"][@"@type"] isEqualToString:@"searchMessagesFilterPinned"];
				NSArray<NSDictionary *> *found = [session.store searchMessagesInChat:request[@"chat_id"] query:request[@"query"] pinnedOnly:pinned fromMessageID:[request[@"from_message_id"] longLongValue]];
				return TGDemoFoundChatMessages(found, request[@"limit"]);
			},
			@"searchMessages": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSArray<NSDictionary *> *found = [session.store searchMessagesWithQuery:request[@"query"]];
				return @{@"@type": @"foundMessages", @"total_count": @(found.count), @"messages": TGDemoPage(found, request[@"limit"]), @"next_offset": @""};
			},
			@"getChatMessageByDate": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				if (![session.store chatWithID:request[@"chat_id"]])
					return TGDemoNotFound(@"Chat");
				NSDictionary *message = [session.store messageNearDate:[request[@"date"] integerValue] inChat:request[@"chat_id"]];
				return message ? message : TGDemoNotFound(@"Message");
			},
			@"addMessageReaction": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSDictionary *type = request[@"reaction_type"];
				if (!type)
					return nil;
				NSArray<NSDictionary *> *updates = [session.store addReaction:type toMessage:request[@"message_id"] inChat:request[@"chat_id"]];
				if (!updates)
					return TGDemoNotFound(@"Message");
				TGDemoEnqueueAll(session, updates);
				return TGDemoOK();
			},
			@"setPollAnswer": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSArray<NSDictionary *> *updates = [session.store answerPollWithOptions:request[@"option_ids"] message:request[@"message_id"] inChat:request[@"chat_id"]];
				if (!updates)
					return TGDemoError(400, @"Message is not a poll");
				TGDemoEnqueueAll(session, updates);
				return TGDemoOK();
			},
			@"getChatActiveStories": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				if (![session.store chatWithID:request[@"chat_id"]])
					return TGDemoNotFound(@"Chat");
				return [session.store activeStoriesOfChat:request[@"chat_id"]];
			},
			@"getMessageAvailableReactions": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSDictionary *reactions = session.store.availableReactions;
				return reactions ? reactions : TGDemoNotFound(@"Reactions");
			},
			@"getChatFolder": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSDictionary *folder = session.store.chatFolder;
				return folder ? folder : TGDemoNotFound(@"Chat folder");
			},
			@"getBasicGroup": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSDictionary *group = [session.store basicGroupWithID:request[@"basic_group_id"]];
				return group ? group : TGDemoNotFound(@"Basic group");
			},
			@"getBasicGroupFullInfo": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSDictionary *info = [session.store basicGroupFullInfoWithID:request[@"basic_group_id"]];
				return info ? info : TGDemoNotFound(@"Basic group");
			},
			@"getSupergroup": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSDictionary *group = [session.store supergroupWithID:request[@"supergroup_id"]];
				return group ? group : TGDemoNotFound(@"Supergroup");
			},
			@"getSupergroupFullInfo": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSDictionary *info = [session.store supergroupFullInfoWithID:request[@"supergroup_id"]];
				return info ? info : TGDemoNotFound(@"Supergroup");
			},
			@"getSupergroupMembers": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSArray<NSDictionary *> *members = [session.store membersOfChat:[session.store chatIDOfSupergroup:request[@"supergroup_id"]]];
				NSUInteger start = MIN((NSUInteger)[request[@"offset"] integerValue], members.count);
				NSUInteger length = MIN((NSUInteger)[request[@"limit"] integerValue], members.count - start);
				return @{@"@type": @"chatMembers", @"total_count": @(members.count), @"members": [members subarrayWithRange:NSMakeRange(start, length)]};
			},
			@"getChatMember": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSDictionary *member = [session.store memberOfChat:request[@"chat_id"] userID:request[@"member_id"][@"user_id"]];
				return member ? member : TGDemoNotFound(@"Chat member");
			},
			@"getChatAdministrators": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSMutableArray *administrators = [NSMutableArray array];
				for (NSDictionary *member in [session.store membersOfChat:request[@"chat_id"]]) {
					if ([member[@"status"][@"@type"] isEqualToString:@"chatMemberStatusCreator"])
						[administrators addObject:@{@"@type": @"chatAdministrator", @"user_id": member[@"member_id"][@"user_id"], @"custom_title": @"", @"is_owner": @YES, @"can_be_edited": @NO}];
				}
				return @{@"@type": @"chatAdministrators", @"administrators": administrators};
			},
			@"getUserLink": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				NSArray<NSString *> *usernames = [session.store userWithID:session.store.accountID][@"usernames"][@"active_usernames"];
				if (usernames.count == 0)
					return TGDemoNotFound(@"User link");
				return @{@"@type": @"userLink", @"url": [NSString stringWithFormat:@"https://t.me/%@", usernames[0]], @"expires_in": @0};
			},
			@"getRecentInlineBots": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				return @{@"@type": @"users", @"total_count": @0, @"user_ids": @[]};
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
			@"getImportedContactCount": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				return @{@"@type": @"count", @"count": @([session.store contactIDs].count)};
			},
			@"setNetworkType": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				return TGDemoOK();
			},
			@"getLinkPreview": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				return TGDemoNotFound(@"Link preview");
			},
			@"getEmojiReaction": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				return TGDemoNotFound(@"Reaction");
			},
			@"getInternalLink": ^NSDictionary *(TGDemoSession *session, NSDictionary *request) {
				return TGDemoInternalLinkAnswer(request);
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
