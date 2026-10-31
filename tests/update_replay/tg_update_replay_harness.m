#import "tg_update_replay_harness.h"
#import "tg_update_replay_accessors.h"
#import "TDLib.h"
#import "TGClient+Private.h"
#import "TGClient+ChatStore.h"
#import "TGClient+UpdateHandling.h"

static NSDictionary *TGReplayParseLine(NSString *line) {
	NSData *data = [line dataUsingEncoding:NSUTF8StringEncoding];
	id object = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;
	return [object isKindOfClass:NSDictionary.class] ? object : nil;
}

static NSException *TGReplayRaised(void (^work)(void)) {
	@try {
		work();
	} @catch (NSException *exception) {
		return exception;
	}
	return nil;
}

static void TGReplayReport(TGTestOutcome *outcome, NSString *label, NSString *accessor, NSException *raised) {
	outcome->failureCount++;
	fprintf(stdout, "       %s, %s raised %s: %s\n", label.UTF8String, accessor.UTF8String,
		raised.name.UTF8String, (raised.reason ?: @"").UTF8String);
}

static void TGReplayDeliver(TGClient *client, NSDictionary *update, TGReplayInsertMode mode) {
	if (mode == TGReplayInsertChatsTyped && [update[@"@type"] isEqual:@"updateNewChat"]) {
		[client mergeChat:[TDChat objectWithJSON:update[@"chat"]]];
		return;
	}
	[client handleUpdate:update];
}

static void TGReplaySweep(TGClient *client, NSString *label, NSArray<NSNumber *> *chatIds,
	NSArray<NSNumber *> *userIds, TGTestOutcome *outcome) {
	for (TGReplayAccessor *accessor in TGReplayAccessors()) {
		NSArray<NSNumber *> *identifiers = @[@0];
		if (accessor.scope == TGReplayScopeChat)
			identifiers = chatIds;
		else if (accessor.scope == TGReplayScopeUser)
			identifiers = userIds;
		for (NSNumber *identifier in identifiers) {
			int64_t value = identifier.longLongValue;
			if (accessor.scope == TGReplayScopeStoredChat && ![client chatForId:value])
				continue;
			NSException *raised = TGReplayRaised(^{
				accessor.read(client, value);
			});
			outcome->checkCount++;
			if (raised)
				TGReplayReport(outcome, label, [NSString stringWithFormat:@"%@(%@)", accessor.name, identifier], raised);
		}
	}
}

TGClient *TGReplayNewClient(void) {
	TGClient *client = [[TGClient alloc] init];
	client.chatsById = [NSMutableDictionary dictionary];
	client.chatActionsByChatId = [NSMutableDictionary dictionary];
	client.slowModeDelayByChatId = [NSMutableDictionary dictionary];
	client.chatActionTimers = [NSMutableDictionary dictionary];
	client.usersById = [NSMutableDictionary dictionary];
	client.userPhotosById = [NSMutableDictionary dictionary];
	client.userPhotoKeysById = [NSMutableDictionary dictionary];
	client.userRecordsById = [NSMutableDictionary dictionary];
	client.userNameLookupStates = [NSMutableDictionary dictionary];
	client.userNameLookupFailures = [NSMutableDictionary dictionary];
	client.userNameRetryDelay = 30;
	client.contactWaiters = [NSMutableArray array];
	client.supergroupsById = [NSMutableDictionary dictionary];
	client.scopeMuteForByScope = [NSMutableDictionary dictionary];
	client.topicNotificationSettingsByKey = [NSMutableDictionary dictionary];
	client.autosaveSettingsByScope = [NSMutableDictionary dictionary];
	client.autosaveExceptionsByChatId = [NSMutableDictionary dictionary];
	client.archivedChats = @[];
	client.folders = @[];
	client.folderDefinitionsById = [NSMutableDictionary dictionary];
	client.chats = @[];
	client.closeBirthdayUsers = @[];
	client.outbox = [NSMutableArray array];
	client.pendingRequests = [NSMutableDictionary dictionary];
	client.fileWaiters = [NSMutableDictionary dictionary];
	client.fileStates = [NSMutableDictionary dictionary];
	client.fileStatesOrder = [NSMutableArray array];
	client.downloadPriorityHints = [NSMutableDictionary dictionary];
	client.outboxLock = [[NSLock alloc] init];
	client.inbox = [NSMutableArray array];
	client.inboxLock = [[NSLock alloc] init];
	client.bridgeSendCounts = [NSMutableDictionary dictionary];
	client.bridgeRecvCounts = [NSMutableDictionary dictionary];
	client.bridgeCountsLock = [[NSLock alloc] init];
	return client;
}

void TGReplayApply(TGClient *client, NSArray<NSString *> *lines, TGReplayInsertMode mode,
	NSArray<NSNumber *> *chatIds, NSArray<NSNumber *> *userIds, TGTestOutcome *outcome) {
	for (NSUInteger index = 0; index < lines.count; index++) {
		NSDictionary *update = TGReplayParseLine(lines[index]);
		outcome->checkCount++;
		if (!update) {
			outcome->failureCount++;
			fprintf(stdout, "       fixture line %lu does not parse as a JSON object\n", (unsigned long)index + 1);
			continue;
		}
		NSString *type = [update[@"@type"] isKindOfClass:NSString.class] ? update[@"@type"] : @"?";
		NSString *label = [NSString stringWithFormat:@"update %lu %@", (unsigned long)index + 1, type];
		NSException *raised = TGReplayRaised(^{
			TGReplayDeliver(client, update, mode);
		});
		if (raised)
			TGReplayReport(outcome, label, @"handleUpdate:", raised);
		TGReplaySweep(client, label, chatIds, userIds, outcome);
	}
}
