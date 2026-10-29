#import "tg_chat_rows_run.h"
#import "tg_chat_rows_tests.h"
#import <objc/runtime.h>
#import "TDLib.h"
#import "TGMessageModel.h"
#import "TGClient.h"
#import "TGClient+Private.h"
#import "TGClient+ChatStore.h"
#import "TGClient+UpdateHandling.h"
#import "TGClient+ChatList.h"
#import "TGClient+ChatState.h"
#import "TGAnimatedStickerFormat.h"
#import "TGFlattenMessage.h"
#import "TGReactionModels.h"
#import "TGMessageModel.h"
#import "TGMessagePresentation.h"
#import "TGMessageItem.h"
#import "TGMessageItemBuilder.h"
#import "TGMessageItemResolvedInputs.h"
#import "TGMessageLayout.h"
#import "TGMessageLayoutCache.h"
#import "TGChatLayoutContext.h"
#import "TGBubbleReuseIdentifier.h"
#import "../update_replay/tg_update_replay_harness.h"

static const NSUInteger TGChatRowsMaxArrayWalk = 32;
static const int TGChatRowsMaxWalkDepth = 10;

@implementation TGChatRowsRun

- (instancetype)initWithFixture:(NSString *)fixture outcome:(TGTestOutcome *)outcome {
	self = [super init];
	if (!self)
		return nil;
	_fixture = [fixture copy];
	_source = @"history";
	_outcome = outcome;
	return self;
}

- (void)report:(NSString *)stage key:(NSString *)key reason:(NSString *)reason {
	self.outcome->failureCount++;
	fprintf(stdout, "       %s [%s] stage %s, key %s: %s\n", self.fixture.UTF8String, self.source.UTF8String,
		stage.UTF8String, key.UTF8String, reason.UTF8String);
}

- (void)guardStage:(NSString *)stage key:(NSString *)key work:(void (^)(void))work {
	@try {
		work();
		self.outcome->checkCount++;
	} @catch (NSException *exception) {
		self.outcome->checkCount++;
		[self report:stage key:key reason:[NSString stringWithFormat:@"%@: %@", exception.name, exception.reason ?: @""]];
	}
}

- (void)expect:(BOOL)condition stage:(NSString *)stage key:(NSString *)key reason:(NSString *)reason {
	self.outcome->checkCount++;
	if (!condition)
		[self report:stage key:key reason:reason];
}

static NSString *TGChatRowsDeclaredClassName(objc_property_t property) {
	const char *attributes = property_getAttributes(property);
	const char *start = strstr(attributes, "T@\"");
	if (!start)
		return nil;
	start += 3;
	const char *end = strchr(start, '"');
	if (!end)
		return nil;
	return [[NSString alloc] initWithBytes:start length:(NSUInteger)(end - start) encoding:NSUTF8StringEncoding];
}

static BOOL TGChatRowsIsAppObject(id value) {
	if (![value isKindOfClass:NSObject.class])
		return NO;
	NSString *name = NSStringFromClass([value class]);
	return [name hasPrefix:@"TD"] || [name hasPrefix:@"TG"];
}

static void TGChatRowsWalkObject(TGChatRowsRun *run, id object, NSString *path, int depth, NSHashTable *visited) {
	if (depth > TGChatRowsMaxWalkDepth || [visited containsObject:object])
		return;
	[visited addObject:object];
	for (Class cls = object_getClass(object); cls && cls != NSObject.class; cls = class_getSuperclass(cls)) {
		unsigned int count = 0;
		objc_property_t *properties = class_copyPropertyList(cls, &count);
		for (unsigned int index = 0; index < count; index++) {
			NSString *name = [NSString stringWithUTF8String:property_getName(properties[index])];
			NSString *childPath = [path stringByAppendingFormat:@".%@", name];
			__block id value = nil;
			[run guardStage:@"walk" key:childPath work:^{
				value = [object valueForKey:name];
			}];
			NSString *declared = TGChatRowsDeclaredClassName(properties[index]);
			Class expected = declared ? NSClassFromString(declared) : Nil;
			if (expected && value && ![value isKindOfClass:expected])
				[run expect:NO stage:@"typed" key:childPath
					reason:[NSString stringWithFormat:@"declared %@, stored %@", declared, NSStringFromClass([value class])]];
			if ([value isKindOfClass:NSArray.class]) {
				NSUInteger element = 0;
				for (id item in value) {
					if (element >= TGChatRowsMaxArrayWalk)
						break;
					if (TGChatRowsIsAppObject(item))
						TGChatRowsWalkObject(run, item, [NSString stringWithFormat:@"%@[%lu]", childPath, (unsigned long)element], depth + 1, visited);
					element++;
				}
			} else if (TGChatRowsIsAppObject(value)) {
				TGChatRowsWalkObject(run, value, childPath, depth + 1, visited);
			}
		}
		free(properties);
	}
}

- (void)walkObject:(id)object path:(NSString *)path {
	if (!object)
		return;
	NSHashTable *visited = [NSHashTable hashTableWithOptions:NSPointerFunctionsObjectPointerPersonality];
	TGChatRowsWalkObject(self, object, path, 0, visited);
}

@end

static TGClient *TGChatRowsNewClient(void) {
	TGClient *client = TGReplayNewClient();
	NSArray *chats = @[
		@{@"@type": @"chat", @"id": @7000000002, @"title": @"Ada Lovelace",
			@"type": @{@"@type": @"chatTypePrivate", @"user_id": @7000000002}},
		@{@"@type": @"chat", @"id": @(-1001000000011), @"title": @"Replay supergroup",
			@"type": @{@"@type": @"chatTypeSupergroup", @"supergroup_id": @1000000011, @"is_channel": @NO}},
		@{@"@type": @"chat", @"id": @(-1001000000012), @"title": @"Replay channel",
			@"type": @{@"@type": @"chatTypeSupergroup", @"supergroup_id": @1000000012, @"is_channel": @YES}},
		@{@"@type": @"chat", @"id": @(-300000001), @"title": @"Replay basic group",
			@"type": @{@"@type": @"chatTypeBasicGroup", @"basic_group_id": @300000001}},
	];
	for (NSDictionary *json in chats)
		[client mergeChat:[TDChat objectWithJSON:json]];
	return client;
}

static void TGChatRowsCheckReactionChips(TGChatRowsRun *run, NSDictionary *flat) {
	NSArray *chips = flat[@"reactionChips"];
	[run expect:[chips isKindOfClass:NSArray.class] stage:@"reactions" key:@"reactionChips"
		reason:@"reactionChips is not an array"];
	if (![chips isKindOfClass:NSArray.class])
		return;
	for (id chip in chips) {
		[run expect:[chip isKindOfClass:TGReactionChip.class] stage:@"reactions" key:@"reactionChips[]"
			reason:[NSString stringWithFormat:@"chip stored as %@", NSStringFromClass([chip class])]];
		if (![chip isKindOfClass:TGReactionChip.class])
			continue;
		TGReactionChip *reaction = chip;
		[run guardStage:@"reactions" key:@"reactionChip.emoji" work:^{ (void)reaction.emoji.length; }];
		[run guardStage:@"reactions" key:@"reactionChip.count" work:^{ (void)reaction.count; }];
		[run guardStage:@"reactions" key:@"reactionChip.chosen" work:^{ (void)reaction.chosen; }];
		[run guardStage:@"reactions" key:@"reactionChip.custom" work:^{ (void)reaction.custom; }];
		[run guardStage:@"reactions" key:@"reactionChip.paid" work:^{ (void)reaction.paid; }];
		[run guardStage:@"reactions" key:@"reactionChip.customEmojiId" work:^{ (void)reaction.customEmojiId.length; }];
		[run guardStage:@"reactions" key:@"reactionChip.canGetAddedReactions" work:^{ (void)reaction.canGetAddedReactions; }];
		[run guardStage:@"reactions" key:@"reactionChip.label" work:^{ (void)reaction.label.length; }];
	}
}

static TGMessageItemResolvedInputs *TGChatRowsResolvedInputs(TGChatRowsRun *run, NSDictionary *flat) {
	TGMessageItemResolvedInputs *resolved = [[TGMessageItemResolvedInputs alloc] init];
	__block BOOL mine = NO;
	__block BOOL isChannelPost = NO;
	__block int64_t senderId = 0;
	[run guardStage:@"resolve" key:@"outgoing" work:^{
		mine = [flat[@"outgoing"] boolValue];
		isChannelPost = TGMessageModel(flat).isChannelPost;
	}];
	[run guardStage:@"resolve" key:@"senderChatId" work:^{
		senderId = TGMessageSenderUserId(flat);
		resolved.senderChatId = TGMessageSenderChatId(flat);
	}];
	[run guardStage:@"resolve" key:@"senderDisplayName" work:^{
		if (run.group && !mine)
			resolved.senderDisplayName = (resolved.senderChatId != 0 && !isChannelPost)
				? [[TGClient shared] cachedTitleForChatId:resolved.senderChatId]
				: [[TGClient shared] nameForUserId:senderId];
	}];
	[run guardStage:@"resolve" key:@"forward" work:^{
		NSString *forwardFrom = flat[@"forward"];
		if (forwardFrom.length) {
			int64_t originChat = [flat[@"forwardChatId"] longLongValue];
			NSString *originTitle = originChat ? [[TGClient shared] cachedTitleForChatId:originChat] : nil;
			resolved.forwardDisplayName = originTitle.length ? originTitle : forwardFrom;
		}
	}];
	[run guardStage:@"resolve" key:@"viaBotId" work:^{
		int64_t viaBotId = TGMessageModel(flat).viaBotUserId;
		if (viaBotId != 0) {
			NSString *username = [[TGClient shared] usernameForUserId:viaBotId];
			resolved.viaBotDisplayName = username.length ? [@"@" stringByAppendingString:username] : nil;
		}
	}];
	[run guardStage:@"resolve" key:@"reply" work:^{
		if ([flat[@"replyId"] isKindOfClass:NSNumber.class]) {
			NSString *quoteBody = flat[@"replyText"];
			if ([flat[@"replyIsFragment"] boolValue] && quoteBody.length)
				quoteBody = [NSString stringWithFormat:@"\u201C%@\u201D", quoteBody];
			resolved.quoteBodyText = quoteBody;
			resolved.quoteAuthorText = flat[@"replyAuthor"];
		}
	}];
	[run guardStage:@"resolve" key:@"service" work:^{
		if ([flat[@"service"] boolValue])
			resolved.serviceLineText = flat[@"serviceActor"];
	}];
	[run guardStage:@"resolve" key:@"reactionChips" work:^{
		resolved.reactionChips = [flat[@"reactionChips"] isKindOfClass:NSArray.class] ? flat[@"reactionChips"] : nil;
	}];
	[run guardStage:@"resolve" key:@"linkPreviewOptions" work:^{
		resolved.linkPreview = [flat[@"linkPreviewOptions"] isKindOfClass:NSDictionary.class] ? flat[@"linkPreviewOptions"] : nil;
	}];
	[run guardStage:@"resolve" key:@"docId" work:^{
		if ([flat[@"docId"] isKindOfClass:NSNumber.class])
			(void)TGIsAnimatedStickerDocName(flat[@"docName"]);
	}];
	[run guardStage:@"resolve" key:@"kind" work:^{
		NSString *rowKind = flat[@"kind"];
		if ([rowKind isEqualToString:@"messageContact"] || [rowKind isEqualToString:@"messageAudio"] ||
			[rowKind isEqualToString:@"messageDocument"]) {
			(void)[flat[@"docName"] length];
			(void)[flat[@"docSize"] longLongValue];
			(void)[flat[@"docLocal"] boolValue];
			(void)[flat[@"audioTitle"] length];
			(void)[flat[@"audioPerformer"] length];
		}
		if ([rowKind isEqualToString:@"messageVoiceNote"])
			(void)[flat[@"waveform"] length];
		(void)[flat[@"date"] doubleValue];
	}];
	return resolved;
}

static NSString *TGChatRowsReuseIdentifier(NSDictionary *flat, BOOL isAlbum) {
	NSString *kind = [flat[@"kind"] isKindOfClass:NSString.class] ? flat[@"kind"] : @"";
	BOOL isService = [flat[@"service"] boolValue];
	BOOL isAnimatedSticker = TGIsAnimatedStickerDocName(flat[@"docName"]);
	BOOL rendersAsSticker = [kind isEqualToString:@"messageSticker"] ||
		[kind isEqualToString:@"messageAnimatedEmoji"] || [kind isEqualToString:@"messageDice"];
	BOOL burns = TGMessageModel(flat).selfDestructType.kind == TDMessageSelfDestructTypeKindMessageSelfDestructTypeImmediately;
	return TGBubbleReuseIdentifierForKind(kind, isAlbum, isService, isAnimatedSticker, rendersAsSticker, burns);
}

static TGMessageItem *TGChatRowsBuildItem(TGChatRowsRun *run, TGMessagePresentation *presentation,
	TGMessageItemResolvedInputs *resolved, NSDictionary *flat) {
	__block TGMessageItem *item = nil;
	BOOL isAlbum = [flat[@"albumId"] isKindOfClass:NSString.class] && [flat[@"albumId"] length] > 0;
	NSString *reuse = TGChatRowsReuseIdentifier(flat, isAlbum);
	[run guardStage:@"item" key:@"itemFromPresentation" work:^{
		item = [TGMessageItemBuilder itemFromPresentation:presentation chatId:run.chatId
			reuseIdentifier:reuse albumMembers:@[] resolved:resolved];
	}];
	if (isAlbum && item) {
		[run guardStage:@"item" key:@"itemFromPresentation(album)" work:^{
			item = [TGMessageItemBuilder itemFromPresentation:presentation chatId:run.chatId
				reuseIdentifier:reuse albumMembers:@[item.message] resolved:resolved];
		}];
	}
	return item;
}

static void TGChatRowsCheckPresentation(TGChatRowsRun *run, TGMessagePresentation *presentation) {
	if (![presentation isKindOfClass:TGMessagePresentation.class]) {
		[run expect:NO stage:@"presentation" key:@"presentationOfFlat" reason:@"no TGMessagePresentation"];
		return;
	}
	NSDictionary *flat = presentation.flat;
	[run expect:[flat isKindOfClass:NSDictionary.class] stage:@"presentation" key:@"flat" reason:@"flat is not a dictionary"];
	if (![flat isKindOfClass:NSDictionary.class])
		return;
	TGChatRowsCheckFlat(run, flat);
	TGChatRowsCheckReactionChips(run, flat);
	TGChatRowsCheckTypedAccessors(run, flat, presentation.message);
	TGChatRowsCheckMediaFacts(run, flat, presentation.message);
	TGMessageItemResolvedInputs *resolved = TGChatRowsResolvedInputs(run, flat);
	TGMessageItem *item = TGChatRowsBuildItem(run, presentation, resolved, flat);
	if (!item) {
		[run expect:NO stage:@"item" key:@"itemFromPresentation" reason:@"no item"];
		return;
	}
	[run walkObject:item path:@"item"];
	TGChatLayoutContext *context = [[TGChatLayoutContext alloc] initWithTableWidth:360 baseFontSize:16
		screenScale:2 isGroup:run.group isWideLayout:NO isSelecting:NO generation:1];
	__block TGMessageLayout *layout = nil;
	[run guardStage:@"layout" key:@"layoutForItem" work:^{
		TGMessageLayoutCache *cache = [[TGMessageLayoutCache alloc] initWithCapacity:8];
		layout = [cache layoutForItem:item context:context];
	}];
	[run expect:layout != nil stage:@"layout" key:@"layoutForItem" reason:@"no layout"];
	if (layout) {
		[run guardStage:@"layout" key:@"height" work:^{ (void)layout.height; }];
		TGChatRowsReadLayout(run, layout);
	}
}

TGTestOutcome TGChatRowsRunFixture(NSString *name) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGChatRowsRun *run = [[TGChatRowsRun alloc] initWithFixture:name outcome:&outcome];
	__block NSDictionary *json = nil;
	[run guardStage:@"decode" key:@"json" work:^{
		NSData *data = [TGChatRowsFixtureJSON(name) dataUsingEncoding:NSUTF8StringEncoding];
		json = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
	}];
	[run expect:[json isKindOfClass:NSDictionary.class] stage:@"decode" key:@"json" reason:@"fixture is not a JSON object"];
	if (![json isKindOfClass:NSDictionary.class])
		return outcome;
	[run expect:[json[@"@type"] isEqualToString:@"message"] stage:@"decode" key:@"@type"
		reason:@"fixture @type is not message"];
	run.chatId = [json[@"chat_id"] longLongValue];
	run.group = run.chatId < 0;

	__block TDMessage *typed = nil;
	[run guardStage:@"typed" key:@"TDMessage" work:^{
		typed = [TDMessage objectWithJSON:json];
	}];
	[run expect:typed != nil stage:@"typed" key:@"TDMessage" reason:@"objectWithJSON: returned nil"];
	if (!typed)
		return outcome;
	[run expect:typed.identifier == [json[@"id"] longLongValue] stage:@"typed" key:@"identifier"
		reason:@"typed identifier differs from the fixture id"];
	[run walkObject:typed path:@"message"];

	TGClient *client = TGChatRowsNewClient();
	[TGClient setSharedInstanceForTesting:client];

	run.source = @"history";
	__block NSDictionary *flat = nil;
	[run guardStage:@"flatten" key:@"TGFlattenMessage" work:^{
		flat = TGFlattenMessage(typed.rawJSON, TGCurrentFlattenContext());
	}];
	if (flat) {
		__block TGMessagePresentation *historyPresentation = nil;
		[run guardStage:@"presentation" key:@"presentationOfFlat" work:^{
			historyPresentation = [TGMessagePresentation presentationOfFlat:flat];
		}];
		TGChatRowsCheckPresentation(run, historyPresentation);
	}

	run.source = @"update";
	NSMutableArray *changes = [NSMutableArray array];
	id token = [[NSNotificationCenter defaultCenter] addObserverForName:TGMessageDidChangeNotification
		object:nil queue:nil usingBlock:^(NSNotification *note) {
			[changes addObject:note.userInfo ?: @{}];
		}];
	[run guardStage:@"update" key:@"updateNewMessage" work:^{
		[client handleUpdate:@{@"@type": @"updateNewMessage", @"message": json}];
	}];
	[[NSNotificationCenter defaultCenter] removeObserver:token];
	TGMessagePresentation *updatePresentation = nil;
	for (NSDictionary *info in changes) {
		if ([info[TGMessageDataKey] isKindOfClass:TGMessagePresentation.class])
			updatePresentation = info[TGMessageDataKey];
	}
	[run expect:updatePresentation != nil stage:@"update" key:@"TGMessageDataKey"
		reason:@"updateNewMessage posted no presentation"];
	if (!updatePresentation)
		return outcome;
	__block TGMessagePresentation *productionPresentation = nil;
	[run guardStage:@"update" key:@"presentationOfFlat" work:^{
		NSDictionary *updateFlat = TGFlattenMessage(updatePresentation.message.rawJSON, TGCurrentFlattenContext());
		productionPresentation = [TGMessagePresentation presentationOfFlat:updateFlat];
	}];
	TGChatRowsCheckPresentation(run, productionPresentation);

	run.source = @"interaction";
	NSDictionary *interaction = [json[@"interaction_info"] isKindOfClass:NSDictionary.class] ? json[@"interaction_info"] : nil;
	if (interaction) {
		__block NSDictionary *payload = nil;
		id infoToken = [[NSNotificationCenter defaultCenter] addObserverForName:TGMessageInteractionInfoDidChangeNotification
			object:nil queue:nil usingBlock:^(NSNotification *note) {
				payload = note.object;
			}];
		[run guardStage:@"interaction" key:@"updateMessageInteractionInfo" work:^{
			[client handleUpdate:@{@"@type": @"updateMessageInteractionInfo", @"chat_id": json[@"chat_id"] ?: @0,
				@"message_id": json[@"id"] ?: @0, @"interaction_info": interaction}];
		}];
		[[NSNotificationCenter defaultCenter] removeObserver:infoToken];
		[run expect:[payload isKindOfClass:NSDictionary.class] stage:@"interaction" key:@"TGMessageInteractionInfoDidChangeNotification"
			reason:@"interaction info update posted no payload"];
		if ([payload isKindOfClass:NSDictionary.class]) {
			TGChatRowsCheckReactionChips(run, @{@"reactionChips": payload[@"chips"] ?: @[]});
			[run guardStage:@"interaction" key:@"views" work:^{ (void)[payload[@"views"] longLongValue]; }];
			[run guardStage:@"interaction" key:@"commentCount" work:^{ (void)[payload[@"commentCount"] longLongValue]; }];
			[run guardStage:@"interaction" key:@"reactions" work:^{ (void)[payload[@"reactions"] length]; }];
		}
	}

	[TGClient setSharedInstanceForTesting:nil];
	return outcome;
}
