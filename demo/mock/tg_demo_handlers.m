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

NSDictionary *TGDemoHandle_setTdlibParameters(TGDemoSession *session, NSDictionary *request) {
	session.store.authorized = YES;
	for (NSDictionary *update in session.store.optionUpdates)
		[session enqueue:update];
	[session enqueue:@{@"@type": @"updateConnectionState", @"state": @{@"@type": @"connectionStateReady"}}];
	[session enqueue:@{@"@type": @"updateAuthorizationState", @"authorization_state": @{@"@type": @"authorizationStateReady"}}];
	return TGDemoOK();
}

NSDictionary *TGDemoHandle_getAuthorizationState(TGDemoSession *session, NSDictionary *request) {
	NSString *state = session.store.authorized ? @"authorizationStateReady" : @"authorizationStateWaitTdlibParameters";
	return @{@"@type": state};
}

NSDictionary *TGDemoHandle_setOption(TGDemoSession *session, NSDictionary *request) {
	[session.store setOption:request[@"value"] named:request[@"name"]];
	return TGDemoOK();
}

NSDictionary *TGDemoHandle_getOption(TGDemoSession *session, NSDictionary *request) {
	NSDictionary *value = [session.store optionNamed:request[@"name"]];
	if (!value)
		return TGDemoError(501, [NSString stringWithFormat:@"demo: option %@ is not mocked", request[@"name"]]);
	return value;
}

NSDictionary *TGDemoHandle_getMe(TGDemoSession *session, NSDictionary *request) {
	return [session.store userWithID:session.store.accountID];
}

NSDictionary *TGDemoHandle_getUser(TGDemoSession *session, NSDictionary *request) {
	NSDictionary *user = [session.store userWithID:request[@"user_id"]];
	return user ? user : TGDemoNotFound(@"User");
}

NSDictionary *TGDemoHandle_loadChats(TGDemoSession *session, NSDictionary *request) {
	NSArray<NSDictionary *> *updates = [session.store announceChatsInList:request[@"chat_list"] limit:[request[@"limit"] integerValue]];
	if (updates.count == 0)
		return TGDemoNotFound(@"Chat list");
	TGDemoEnqueueAll(session, updates);
	return TGDemoOK();
}

NSDictionary *TGDemoHandle_getChats(TGDemoSession *session, NSDictionary *request) {
	NSArray<NSNumber *> *ids = [session.store announcedChatIDsInList:request[@"chat_list"] limit:[request[@"limit"] integerValue]];
	return @{@"@type": @"chats", @"total_count": @(ids.count), @"chat_ids": ids};
}

NSDictionary *TGDemoHandle_getChat(TGDemoSession *session, NSDictionary *request) {
	NSDictionary *chat = [session.store chatWithID:request[@"chat_id"]];
	return chat ? chat : TGDemoNotFound(@"Chat");
}

NSDictionary *TGDemoHandle_getScopeNotificationSettings(TGDemoSession *session, NSDictionary *request) {
	return [session.store scopeSettingsForScope:request[@"scope"]];
}

NSDictionary *TGDemoHandle_getAutosaveSettings(TGDemoSession *session, NSDictionary *request) {
	return session.store.autosaveSettings;
}

NSDictionary *TGDemoHandle_optimizeStorage(TGDemoSession *session, NSDictionary *request) {
	return session.store.storageStatistics;
}

NSDictionary *TGDemoHandle_loadSavedMessagesTopics(TGDemoSession *session, NSDictionary *request) {
	NSArray<NSDictionary *> *updates = [session.store announceSavedTopicsWithLimit:[request[@"limit"] integerValue]];
	if (updates.count == 0)
		return TGDemoNotFound(@"Saved Messages topics");
	TGDemoEnqueueAll(session, updates);
	return TGDemoOK();
}

NSDictionary *TGDemoHandle_getSavedMessagesTopicHistory(TGDemoSession *session, NSDictionary *request) {
	NSArray<NSDictionary *> *history = [session.store historyInSavedTopic:request[@"saved_messages_topic_id"] fromMessageID:[request[@"from_message_id"] longLongValue] offset:[request[@"offset"] longLongValue] limit:[request[@"limit"] integerValue]];
	return @{@"@type": @"messages", @"total_count": @([session.store messageCountInSavedTopic:request[@"saved_messages_topic_id"]]), @"messages": history};
}

NSDictionary *TGDemoHandle_loadActiveStories(TGDemoSession *session, NSDictionary *request) {
	return TGDemoNotFound(@"Active stories");
}

NSDictionary *TGDemoHandle_getChatHistory(TGDemoSession *session, NSDictionary *request) {
	NSNumber *chatID = request[@"chat_id"];
	if (![session.store chatWithID:chatID])
		return TGDemoNotFound(@"Chat");
	NSArray<NSDictionary *> *history = [session.store historyInChat:chatID fromMessageID:[request[@"from_message_id"] longLongValue] offset:[request[@"offset"] longLongValue] limit:[request[@"limit"] integerValue]];
	return @{@"@type": @"messages", @"total_count": @([session.store messageCountInChat:chatID]), @"messages": history};
}

NSDictionary *TGDemoHandle_getMessage(TGDemoSession *session, NSDictionary *request) {
	NSDictionary *message = [session.store messageWithID:request[@"message_id"] inChat:request[@"chat_id"]];
	return message ? message : TGDemoNotFound(@"Message");
}

NSDictionary *TGDemoHandle_viewMessages(TGDemoSession *session, NSDictionary *request) {
	NSNumber *chatID = request[@"chat_id"];
	if (![session.store chatWithID:chatID])
		return TGDemoNotFound(@"Chat");
	[session enqueue:[session.store markChatReadInbox:chatID]];
	return TGDemoOK();
}

NSDictionary *TGDemoHandle_toggleChatIsMarkedAsUnread(TGDemoSession *session, NSDictionary *request) {
	if (![session.store chatWithID:request[@"chat_id"]])
		return TGDemoNotFound(@"Chat");
	[session enqueue:[session.store setMarkedAsUnread:[request[@"is_marked_as_unread"] boolValue] inChat:request[@"chat_id"]]];
	return TGDemoOK();
}

NSDictionary *TGDemoHandle_toggleChatIsPinned(TGDemoSession *session, NSDictionary *request) {
	if (![session.store chatWithID:request[@"chat_id"]])
		return TGDemoNotFound(@"Chat");
	NSDictionary *update = [session.store setChatPinned:[request[@"is_pinned"] boolValue] inList:request[@"chat_list"] chat:request[@"chat_id"]];
	if (!update)
		return TGDemoError(400, @"Chat is not in this list");
	[session enqueue:update];
	return TGDemoOK();
}

NSDictionary *TGDemoHandle_addChatToList(TGDemoSession *session, NSDictionary *request) {
	if (![session.store chatWithID:request[@"chat_id"]])
		return TGDemoNotFound(@"Chat");
	TGDemoEnqueueAll(session, [session.store moveChat:request[@"chat_id"] toList:request[@"chat_list"]]);
	return TGDemoOK();
}

NSDictionary *TGDemoHandle_readChatList(TGDemoSession *session, NSDictionary *request) {
	TGDemoEnqueueAll(session, [session.store markListRead:request[@"chat_list"]]);
	return TGDemoOK();
}

NSDictionary *TGDemoHandle_openChat(TGDemoSession *session, NSDictionary *request) {
	if (![session.store chatWithID:request[@"chat_id"]])
		return TGDemoNotFound(@"Chat");
	TGDemoEnqueueAll(session, [session.store typingUpdatesForChat:request[@"chat_id"]]);
	return TGDemoOK();
}

NSDictionary *TGDemoHandle_closeChat(TGDemoSession *session, NSDictionary *request) {
	if (![session.store chatWithID:request[@"chat_id"]])
		return TGDemoNotFound(@"Chat");
	return TGDemoOK();
}

NSDictionary *TGDemoHandle_sendChatAction(TGDemoSession *session, NSDictionary *request) {
	if (![session.store chatWithID:request[@"chat_id"]])
		return TGDemoNotFound(@"Chat");
	return TGDemoOK();
}

NSDictionary *TGDemoHandle_sendMessage(TGDemoSession *session, NSDictionary *request) {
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
}

NSDictionary *TGDemoHandle_editMessageText(TGDemoSession *session, NSDictionary *request) {
	NSDictionary *input = request[@"input_message_content"];
	if (![input[@"@type"] isEqualToString:@"inputMessageText"] || !input[@"text"][@"text"])
		return nil;
	NSArray<NSDictionary *> *updates = [session.store editMessage:request[@"message_id"] inChat:request[@"chat_id"] text:input[@"text"][@"text"] date:TGDemoNow()];
	if (!updates)
		return TGDemoError(400, @"Message can't be edited");
	TGDemoEnqueueAll(session, updates);
	return [session.store messageWithID:request[@"message_id"] inChat:request[@"chat_id"]];
}

NSDictionary *TGDemoHandle_forwardMessages(TGDemoSession *session, NSDictionary *request) {
	NSNumber *chatID = request[@"chat_id"];
	if (![session.store chatWithID:chatID] || ![session.store chatWithID:request[@"from_chat_id"]])
		return TGDemoNotFound(@"Chat");
	NSArray<NSMutableDictionary *> *copies = [session.store forwardMessages:request[@"message_ids"] fromChat:request[@"from_chat_id"] toChat:chatID date:TGDemoNow()];
	for (NSDictionary *copy in copies)
		[session enqueue:@{@"@type": @"updateNewMessage", @"message": copy}];
	if (copies.count > 0)
		[session enqueue:@{@"@type": @"updateChatLastMessage", @"chat_id": chatID, @"last_message": copies.lastObject, @"positions": [session.store positionsOfChat:chatID]}];
	return @{@"@type": @"messages", @"total_count": @(copies.count), @"messages": copies};
}

NSDictionary *TGDemoHandle_deleteMessages(TGDemoSession *session, NSDictionary *request) {
	if (![session.store chatWithID:request[@"chat_id"]])
		return TGDemoNotFound(@"Chat");
	TGDemoEnqueueAll(session, [session.store deleteMessages:request[@"message_ids"] inChat:request[@"chat_id"]]);
	return TGDemoOK();
}

NSDictionary *TGDemoHandle_getChatPinnedMessage(TGDemoSession *session, NSDictionary *request) {
	NSDictionary *message = [session.store pinnedMessageInChat:request[@"chat_id"]];
	return message ? message : TGDemoNotFound(@"Message");
}

NSDictionary *TGDemoHandle_pinChatMessage(TGDemoSession *session, NSDictionary *request) {
	NSArray<NSDictionary *> *updates = [session.store setPinned:YES message:request[@"message_id"] inChat:request[@"chat_id"]];
	if (!updates)
		return TGDemoNotFound(@"Message");
	TGDemoEnqueueAll(session, updates);
	return TGDemoOK();
}

NSDictionary *TGDemoHandle_unpinChatMessage(TGDemoSession *session, NSDictionary *request) {
	NSArray<NSDictionary *> *updates = [session.store setPinned:NO message:request[@"message_id"] inChat:request[@"chat_id"]];
	if (!updates)
		return TGDemoNotFound(@"Message");
	TGDemoEnqueueAll(session, updates);
	return TGDemoOK();
}

NSDictionary *TGDemoHandle_unpinAllChatMessages(TGDemoSession *session, NSDictionary *request) {
	if (![session.store chatWithID:request[@"chat_id"]])
		return TGDemoNotFound(@"Chat");
	TGDemoEnqueueAll(session, [session.store unpinAllInChat:request[@"chat_id"]]);
	return TGDemoOK();
}

NSDictionary *TGDemoHandle_searchChatMessages(TGDemoSession *session, NSDictionary *request) {
	if (![session.store chatWithID:request[@"chat_id"]])
		return TGDemoNotFound(@"Chat");
	BOOL pinned = [request[@"filter"][@"@type"] isEqualToString:@"searchMessagesFilterPinned"];
	NSArray<NSDictionary *> *found = [session.store searchMessagesInChat:request[@"chat_id"] query:request[@"query"] pinnedOnly:pinned fromMessageID:[request[@"from_message_id"] longLongValue]];
	return TGDemoFoundChatMessages(found, request[@"limit"]);
}

NSDictionary *TGDemoHandle_searchMessages(TGDemoSession *session, NSDictionary *request) {
	NSArray<NSDictionary *> *found = [session.store searchMessagesWithQuery:request[@"query"]];
	return @{@"@type": @"foundMessages", @"total_count": @(found.count), @"messages": TGDemoPage(found, request[@"limit"]), @"next_offset": @""};
}

NSDictionary *TGDemoHandle_getChatMessageByDate(TGDemoSession *session, NSDictionary *request) {
	if (![session.store chatWithID:request[@"chat_id"]])
		return TGDemoNotFound(@"Chat");
	NSDictionary *message = [session.store messageNearDate:[request[@"date"] integerValue] inChat:request[@"chat_id"]];
	return message ? message : TGDemoNotFound(@"Message");
}

NSDictionary *TGDemoHandle_addMessageReaction(TGDemoSession *session, NSDictionary *request) {
	NSDictionary *type = request[@"reaction_type"];
	if (!type)
		return nil;
	NSArray<NSDictionary *> *updates = [session.store addReaction:type toMessage:request[@"message_id"] inChat:request[@"chat_id"]];
	if (!updates)
		return TGDemoNotFound(@"Message");
	TGDemoEnqueueAll(session, updates);
	return TGDemoOK();
}

NSDictionary *TGDemoHandle_setPollAnswer(TGDemoSession *session, NSDictionary *request) {
	NSArray<NSDictionary *> *updates = [session.store answerPollWithOptions:request[@"option_ids"] message:request[@"message_id"] inChat:request[@"chat_id"]];
	if (!updates)
		return TGDemoError(400, @"Message is not a poll");
	TGDemoEnqueueAll(session, updates);
	return TGDemoOK();
}

NSDictionary *TGDemoHandle_getChatActiveStories(TGDemoSession *session, NSDictionary *request) {
	if (![session.store chatWithID:request[@"chat_id"]])
		return TGDemoNotFound(@"Chat");
	return [session.store activeStoriesOfChat:request[@"chat_id"]];
}

NSDictionary *TGDemoHandle_getMessageAvailableReactions(TGDemoSession *session, NSDictionary *request) {
	NSDictionary *reactions = session.store.availableReactions;
	return reactions ? reactions : TGDemoNotFound(@"Reactions");
}

NSDictionary *TGDemoHandle_getChatFolder(TGDemoSession *session, NSDictionary *request) {
	NSDictionary *folder = session.store.chatFolder;
	return folder ? folder : TGDemoNotFound(@"Chat folder");
}

NSDictionary *TGDemoHandle_getBasicGroup(TGDemoSession *session, NSDictionary *request) {
	NSDictionary *group = [session.store basicGroupWithID:request[@"basic_group_id"]];
	return group ? group : TGDemoNotFound(@"Basic group");
}

NSDictionary *TGDemoHandle_getBasicGroupFullInfo(TGDemoSession *session, NSDictionary *request) {
	NSDictionary *info = [session.store basicGroupFullInfoWithID:request[@"basic_group_id"]];
	return info ? info : TGDemoNotFound(@"Basic group");
}

NSDictionary *TGDemoHandle_getSupergroup(TGDemoSession *session, NSDictionary *request) {
	NSDictionary *group = [session.store supergroupWithID:request[@"supergroup_id"]];
	return group ? group : TGDemoNotFound(@"Supergroup");
}

NSDictionary *TGDemoHandle_getSupergroupFullInfo(TGDemoSession *session, NSDictionary *request) {
	NSDictionary *info = [session.store supergroupFullInfoWithID:request[@"supergroup_id"]];
	return info ? info : TGDemoNotFound(@"Supergroup");
}

NSDictionary *TGDemoHandle_getSupergroupMembers(TGDemoSession *session, NSDictionary *request) {
	NSArray<NSDictionary *> *members = [session.store membersOfChat:[session.store chatIDOfSupergroup:request[@"supergroup_id"]]];
	NSUInteger start = MIN((NSUInteger)[request[@"offset"] integerValue], members.count);
	NSUInteger length = MIN((NSUInteger)[request[@"limit"] integerValue], members.count - start);
	return @{@"@type": @"chatMembers", @"total_count": @(members.count), @"members": [members subarrayWithRange:NSMakeRange(start, length)]};
}

NSDictionary *TGDemoHandle_getChatMember(TGDemoSession *session, NSDictionary *request) {
	NSDictionary *member = [session.store memberOfChat:request[@"chat_id"] userID:request[@"member_id"][@"user_id"]];
	return member ? member : TGDemoNotFound(@"Chat member");
}

NSDictionary *TGDemoHandle_getChatAdministrators(TGDemoSession *session, NSDictionary *request) {
	NSMutableArray *administrators = [NSMutableArray array];
	for (NSDictionary *member in [session.store membersOfChat:request[@"chat_id"]]) {
		if ([member[@"status"][@"@type"] isEqualToString:@"chatMemberStatusCreator"])
			[administrators addObject:@{@"@type": @"chatAdministrator", @"user_id": member[@"member_id"][@"user_id"], @"custom_title": @"", @"is_owner": @YES, @"can_be_edited": @NO}];
	}
	return @{@"@type": @"chatAdministrators", @"administrators": administrators};
}

NSDictionary *TGDemoHandle_getUserLink(TGDemoSession *session, NSDictionary *request) {
	NSArray<NSString *> *usernames = [session.store userWithID:session.store.accountID][@"usernames"][@"active_usernames"];
	if (usernames.count == 0)
		return TGDemoNotFound(@"User link");
	return @{@"@type": @"userLink", @"url": [NSString stringWithFormat:@"https://t.me/%@", usernames[0]], @"expires_in": @0};
}

NSDictionary *TGDemoHandle_getRecentInlineBots(TGDemoSession *session, NSDictionary *request) {
	return @{@"@type": @"users", @"total_count": @0, @"user_ids": @[]};
}

NSDictionary *TGDemoHandle_getUserFullInfo(TGDemoSession *session, NSDictionary *request) {
	NSDictionary *info = [session.store fullInfoOfUser:request[@"user_id"]];
	return info ? info : TGDemoNotFound(@"User");
}

NSDictionary *TGDemoHandle_getUserProfilePhotos(TGDemoSession *session, NSDictionary *request) {
	if (![session.store userWithID:request[@"user_id"]])
		return TGDemoNotFound(@"User");
	return @{@"@type": @"chatPhotos", @"total_count": @0, @"photos": @[]};
}

NSDictionary *TGDemoHandle_getImportedContactCount(TGDemoSession *session, NSDictionary *request) {
	return @{@"@type": @"count", @"count": @([session.store contactIDs].count)};
}

NSDictionary *TGDemoHandle_setNetworkType(TGDemoSession *session, NSDictionary *request) {
	return TGDemoOK();
}

NSDictionary *TGDemoHandle_getLinkPreview(TGDemoSession *session, NSDictionary *request) {
	return TGDemoNotFound(@"Link preview");
}

NSDictionary *TGDemoHandle_getEmojiReaction(TGDemoSession *session, NSDictionary *request) {
	return TGDemoNotFound(@"Reaction");
}

NSDictionary *TGDemoHandle_getInternalLink(TGDemoSession *session, NSDictionary *request) {
	return TGDemoInternalLinkAnswer(request);
}

NSDictionary *TGDemoHandle_getContacts(TGDemoSession *session, NSDictionary *request) {
	NSArray<NSNumber *> *ids = [session.store contactIDs];
	return @{@"@type": @"users", @"total_count": @(ids.count), @"user_ids": ids};
}

NSDictionary *TGDemoHandle_searchUserByPhoneNumber(TGDemoSession *session, NSDictionary *request) {
	NSDictionary *user = [session.store userWithPhoneNumber:request[@"phone_number"]];
	return user ? user : TGDemoNotFound(@"User");
}

NSDictionary *TGDemoHandle_createPrivateChat(TGDemoSession *session, NSDictionary *request) {
	NSDictionary *chat = [session.store privateChatWithUserID:request[@"user_id"]];
	return chat ? chat : TGDemoNotFound(@"Chat");
}

NSDictionary *TGDemoHandle_checkChatUsername(TGDemoSession *session, NSDictionary *request) {
	return @{@"@type": @"checkChatUsernameResultOk"};
}

NSDictionary *TGDemoHandle_setName(TGDemoSession *session, NSDictionary *request) {
	NSDictionary *user = [session.store renameAccountFirstName:request[@"first_name"] lastName:request[@"last_name"]];
	[session enqueue:@{@"@type": @"updateUser", @"user": user}];
	return TGDemoOK();
}

NSDictionary *TGDemoHandle_setBio(TGDemoSession *session, NSDictionary *request) {
	NSDictionary *info = [session.store setAccountBio:request[@"bio"]];
	if (!info)
		return nil;
	[session enqueue:@{@"@type": @"updateUserFullInfo", @"user_id": session.store.accountID, @"user_full_info": info}];
	return TGDemoOK();
}

NSDictionary *TGDemoHandle_setUsername(TGDemoSession *session, NSDictionary *request) {
	NSDictionary *user = [session.store setAccountUsername:request[@"username"]];
	[session enqueue:@{@"@type": @"updateUser", @"user": user}];
	return TGDemoOK();
}

NSDictionary *TGDemoHandle_getActiveSessions(TGDemoSession *session, NSDictionary *request) {
	return @{@"@type": @"sessions", @"sessions": session.store.sessions, @"inactive_session_ttl_days": @180};
}

NSDictionary *TGDemoHandle_terminateSession(TGDemoSession *session, NSDictionary *request) {
	[session.store terminateSessionWithID:request[@"session_id"]];
	return TGDemoOK();
}

NSDictionary *TGDemoHandle_getAccountTtl(TGDemoSession *session, NSDictionary *request) {
	return [session.store accountObjectOfType:@"accountTtl"];
}

NSDictionary *TGDemoHandle_setAccountTtl(TGDemoSession *session, NSDictionary *request) {
	[session.store setAccountObject:request[@"ttl"]];
	return TGDemoOK();
}

NSDictionary *TGDemoHandle_getUserPrivacySettingRules(TGDemoSession *session, NSDictionary *request) {
	return [session.store privacyRulesForSetting:request[@"setting"]];
}

NSDictionary *TGDemoHandle_setUserPrivacySettingRules(TGDemoSession *session, NSDictionary *request) {
	[session.store setPrivacyRules:request[@"rules"] forSetting:request[@"setting"]];
	return TGDemoOK();
}

NSDictionary *TGDemoHandle_getBlockedMessageSenders(TGDemoSession *session, NSDictionary *request) {
	return @{@"@type": @"messageSenders", @"total_count": @0, @"senders": @[]};
}

NSDictionary *TGDemoHandle_getPasswordState(TGDemoSession *session, NSDictionary *request) {
	return [session.store accountObjectOfType:@"passwordState"];
}

NSDictionary *TGDemoHandle_getStorageStatistics(TGDemoSession *session, NSDictionary *request) {
	return session.store.storageStatistics;
}

NSDictionary *TGDemoHandle_getNetworkStatistics(TGDemoSession *session, NSDictionary *request) {
	return [session.store accountObjectOfType:@"networkStatistics"];
}

NSDictionary *TGDemoHandle_getAutoDownloadSettingsPresets(TGDemoSession *session, NSDictionary *request) {
	return [session.store accountObjectOfType:@"autoDownloadSettingsPresets"];
}

NSDictionary *TGDemoHandle_getPremiumState(TGDemoSession *session, NSDictionary *request) {
	return [session.store accountObjectOfType:@"premiumState"];
}

NSDictionary *TGDemoHandle_getCountryCode(TGDemoSession *session, NSDictionary *request) {
	return [session.store accountObjectOfType:@"text"];
}

NSDictionary *TGDemoHandle_getProxies(TGDemoSession *session, NSDictionary *request) {
	return [session.store accountObjectOfType:@"addedProxies"];
}

NSDictionary *TGDemoHandle_getFile(TGDemoSession *session, NSDictionary *request) {
	return TGDemoFileAnswer(session, request);
}

NSDictionary *TGDemoHandle_downloadFile(TGDemoSession *session, NSDictionary *request) {
	return TGDemoFileAnswer(session, request);
}

NSDictionary *TGDemoHandle_cancelDownloadFile(TGDemoSession *session, NSDictionary *request) {
	return TGDemoOK();
}

NSDictionary *TGDemoHandle_getInstalledStickerSets(TGDemoSession *session, NSDictionary *request) {
	NSArray<NSDictionary *> *sets = [session.store stickerSetsOfType:request[@"sticker_type"][@"@type"]];
	return @{@"@type": @"stickerSets", @"total_count": @(sets.count), @"sets": sets};
}

NSDictionary *TGDemoHandle_getRecentStickers(TGDemoSession *session, NSDictionary *request) {
	return @{@"@type": @"stickers", @"stickers": @[]};
}

NSDictionary *TGDemoHandle_getFavoriteStickers(TGDemoSession *session, NSDictionary *request) {
	return @{@"@type": @"stickers", @"stickers": @[]};
}

NSDictionary *TGDemoHandle_getGreetingStickers(TGDemoSession *session, NSDictionary *request) {
	return @{@"@type": @"stickers", @"stickers": @[]};
}

NSDictionary *TGDemoHandle_getSavedAnimations(TGDemoSession *session, NSDictionary *request) {
	return @{@"@type": @"animations", @"animations": @[]};
}

NSDictionary *TGDemoHandle_close(TGDemoSession *session, NSDictionary *request) {
	[session enqueueAfterAnswer:@{@"@type": @"updateAuthorizationState", @"authorization_state": @{@"@type": @"authorizationStateClosed"}}];
	return TGDemoOK();
}
