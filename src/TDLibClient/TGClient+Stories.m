#import "TGClient+ChatState.h"
#import "TGClient+Private.h"
#import "TGClient+TypedAnswer.h"
#import "TGBase64.h"
#import "TGClient+Notifications.h"
#import "TGReactionNotificationDraft.h"
#import "TGClient+Stories.h"
#import "TGClient+Contacts.h"
#import "TGClient+Storage.h"
#import "TGAutoDownloadDraft.h"
#import "TGAutoDownloadSettings.h"
#import "TDAutoDownloadSettings.h"
#import "TDNetworkType.h"
#import "TGAccountManager.h"
#import "TGFlattenStory.h"
#import "TGStoryDerivation.h"
#import "TDStory.h"
#import "TDStoryInteractionTypeView.h"
#import "TDReportStoryResultOptionRequired.h"
#import "TDReportStoryResultTextRequired.h"
#import "TDReportOption.h"
#import "TGStoryComposer.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDError.h"
#import "TDObject.h"
#import "TDOk.h"
#import "TDLoadActiveStories.h"
#import "TDStoryList.h"
#import "TDStoryListMain.h"
#import "TDStoryListArchive.h"
#import "TDSetChatActiveStoriesList.h"
#import "TDGetChatActiveStories.h"
#import "TDChatActiveStories.h"
#import "TDStoryInfo.h"
#import "TDGetStory.h"
#import "TDStory.h"
#import "TDOpenStory.h"
#import "TDCloseStory.h"
#import "TDGetStoryAvailableReactions.h"
#import "TDAvailableReactions.h"
#import "TDAvailableReaction.h"
#import "TDSetStoryReaction.h"
#import "TDReactionType.h"
#import "TDReactionTypeEmoji.h"
#import "TDGetStoryInteractions.h"
#import "TDGetChatStoryInteractions.h"
#import "TDStoryInteractions.h"
#import "TDStoryInteraction.h"
#import "TDStoryInteractionType.h"
#import "TDSendMessage.h"
#import "TDInputMessageReplyToStory.h"
#import "TDInputMessageText.h"
#import "TDFormattedText.h"
#import "TDMessage.h"
#import "TDGetStoryPublicForwards.h"
#import "TDPublicForwards.h"
#import "TDPublicForward.h"
#import "TDPublicForwardStory.h"
#import "TDPublicForwardMessage.h"
#import "TDCanPostStory.h"
#import "TDCanPostStoryResult.h"
#import "TDGetChatsToPostStories.h"
#import "TDChats.h"
#import "TDPostStory.h"
#import "TDEditStory.h"
#import "TDDeleteStory.h"
#import "TDInputStoryContent.h"
#import "TDInputStoryContentPhoto.h"
#import "TDInputStoryContentVideo.h"
#import "TDInputFile.h"
#import "TDInputFileLocal.h"
#import "TDInputFileId.h"
#import "TDInputStoryAreas.h"
#import "TDInputStoryArea.h"
#import "TDInputStoryAreaType.h"
#import "TDInputStoryAreaTypeLink.h"
#import "TDInputStoryAreaTypeLocation.h"
#import "TDInputStoryAreaTypeMessage.h"
#import "TDInputStoryAreaTypeSuggestedReaction.h"
#import "TDStoryAreaPosition.h"
#import "TDLocation.h"
#import "TDLocationAddress.h"
#import "TDStoryFullId.h"
#import "TDGetOption.h"
#import "TDOptionValue.h"
#import "TDOptionValueInteger.h"
#import "TDGetMessageProperties.h"
#import "TDMessageProperties.h"
#import "TDSetStoryPrivacySettings.h"
#import "TDStoryPrivacySettings.h"
#import "TDStoryPrivacySettingsCloseFriends.h"
#import "TDStoryPrivacySettingsSelectedUsers.h"
#import "TDStoryPrivacySettingsContacts.h"
#import "TDStoryPrivacySettingsEveryone.h"
#import "TDGetBlockedMessageSenders.h"
#import "TDMessageSenders.h"
#import "TDMessageSender.h"
#import "TDMessageSenderChat.h"
#import "TDMessageSenderUser.h"
#import "TDBlockList.h"
#import "TDBlockListStories.h"
#import "TDSetMessageSenderBlockList.h"
#import "TDGetChatArchivedStories.h"
#import "TDGetChatPostedToChatPageStories.h"
#import "TDStories.h"
#import "TDStory.h"
#import "TDToggleStoryIsPostedToChatPage.h"
#import "TDSetChatPinnedStories.h"
#import "TDGetChatStoryAlbums.h"
#import "TDStoryAlbums.h"
#import "TDStoryAlbum.h"
#import "TDCreateStoryAlbum.h"
#import "TDSetStoryAlbumName.h"
#import "TDDeleteStoryAlbum.h"
#import "TDReorderStoryAlbums.h"
#import "TDGetStoryAlbumStories.h"
#import "TDAddStoryAlbumStories.h"
#import "TDRemoveStoryAlbumStories.h"
#import "TDReorderStoryAlbumStories.h"
#import "TDSearchPublicStoriesByTag.h"
#import "TDSearchPublicStoriesByVenue.h"
#import "TDSearchPublicStoriesByLocation.h"
#import "TDFoundStories.h"
#import "TDGetInternalLinkType.h"
#import "TDInternalLinkType.h"
#import "TDInternalLinkTypeStory.h"
#import "TDSearchPublicChat.h"
#import "TDChat.h"
#import "TDActivateStoryStealthMode.h"
#import "TDGetStoryStatistics.h"
#import "TDStoryStatistics.h"
#import "TDStatisticalGraph.h"
#import "TDEditStoryCover.h"
#import "TDReportStory.h"
#import "TDReportStoryResult.h"
#import "TDGetChat.h"
#import "TDSetChatNotificationSettings.h"
#import "TDChatNotificationSettings.h"
#import "TDGetStoryNotificationSettingsExceptions.h"
#import "TDUpdate.h"

static const int32_t TGStoriesFailureCode = 500;

static TDError *TGStoriesFailure(NSString *message) {
	return [[TDError alloc] initWithCode:TGStoriesFailureCode message:message];
}

static NSArray *TGStoryArray(id value) {
	return [value isKindOfClass:NSArray.class] ? value : @[];
}

static NSDictionary *TGStoryDict(id value) {
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

static NSString *TGStoryString(id value) {
	return [value isKindOfClass:NSString.class] ? value : @"";
}

static NSNumber *TGStoryNumber(id value) {
	return [value isKindOfClass:NSNumber.class] ? value : nil;
}

static NSString *TGStoryText(NSString *value) {
	if (value)
		return value;
	return @"";
}

static int32_t TGStoryPageLimit(NSInteger limit, int32_t pageSize) {
	if (limit > 0)
		return (int32_t)limit;
	return pageSize;
}

static NSArray *TGStoryIdList(NSArray *ids) {
	NSMutableArray *out = [NSMutableArray array];
	for (id one in TGStoryArray(ids)) {
		NSNumber *n = TGStoryNumber(one);
		if (n)
			[out addObject:n];
	}
	return out;
}

static NSString *TGStorySenderName(TGClient *client, int64_t senderId) {
	if (!client || senderId == 0)
		return @"";
	if (senderId > 0)
		return [client nameForUserId:senderId] ?: @"";
	NSDictionary *known = TGStoryDict(client.chatsById[@(senderId)]);
	NSString *title = TGStoryString(known[@"title"]);
	if (title.length)
		return title;
	for (NSDictionary *c in client.chats) {
		if ([TGStoryDict(c)[@"id"] longLongValue] == senderId)
			return TGStoryString(c[@"title"]);
	}
	for (NSDictionary *c in client.archivedChats) {
		if ([TGStoryDict(c)[@"id"] longLongValue] == senderId)
			return TGStoryString(c[@"title"]);
	}
	return @"";
}

NSString *const TGStoryUpdateNotification = @"TGStoryUpdateNotification";

@interface TGStoryPostWatcher : NSObject

+ (void)watchChat:(int64_t)chatId
		  storyId:(NSInteger)storyId
			 path:(NSString *)path
		 progress:(void (^)(float fraction))progress
	   completion:(void (^)(NSDictionary *story, TDError *error))completion;

+ (void)cancelAllForAccountSwitch;

@end

static NSMutableArray *TGStoryPostWatchers(void) {
	static NSMutableArray *watchers = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{ watchers = [[NSMutableArray alloc] init]; });
	return watchers;
}

@implementation TGStoryPostWatcher {
	int64_t _chatId;
	NSInteger _storyId;
	NSString *_path;
	void (^_progress)(float);
	void (^_completion)(NSDictionary *, TDError *);
	NSTimer *_deadline;
	BOOL _finished;
	id _storyUpdateObserverToken;
}

+ (void)watchChat:(int64_t)chatId
		  storyId:(NSInteger)storyId
			 path:(NSString *)path
		 progress:(void (^)(float))progress
	   completion:(void (^)(NSDictionary *, TDError *))completion {
	TGStoryPostWatcher *watcher = [[TGStoryPostWatcher alloc] init];
	watcher->_chatId = chatId;
	watcher->_storyId = storyId;
	watcher->_path = [path copy];
	watcher->_progress = [progress copy];
	watcher->_completion = [completion copy];
	[TGStoryPostWatchers() addObject:watcher];
	__weak TGStoryPostWatcher *weakWatcher = watcher;
	watcher->_storyUpdateObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:TGStoryUpdateNotification
					object:nil
					 queue:nil
				usingBlock:^(NSNotification *note) {
					__strong TGStoryPostWatcher *strongWatcher = weakWatcher;
					if (!strongWatcher)
						return;
					[strongWatcher handleStoryUpdate:note];
				}];
	[watcher armDeadline];
}

- (void)dealloc {
	[_deadline invalidate];
	[[NSNotificationCenter defaultCenter] removeObserver:self];
	if (_storyUpdateObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_storyUpdateObserverToken];
}

- (void)armDeadline {
	[_deadline invalidate];
	_deadline = [NSTimer scheduledTimerWithTimeInterval:180.0
												 target:self
											   selector:@selector(deadlinePassed)
											   userInfo:nil
												repeats:NO];
}

- (void)deadlinePassed {
	_deadline = nil;
	[self finishWithStory:nil
					error:TGStoriesFailure(TGStr_Story_PostError_UploadStalled())];
}

- (void)finishWithStory:(NSDictionary *)story error:(TDError *)error {
	if (_finished)
		return;
	_finished = YES;
	[_deadline invalidate];
	_deadline = nil;
	[[NSNotificationCenter defaultCenter] removeObserver:self];
	if (_storyUpdateObserverToken) {
		[[NSNotificationCenter defaultCenter] removeObserver:_storyUpdateObserverToken];
		_storyUpdateObserverToken = nil;
	}

	void (^completion)(NSDictionary *, TDError *) = _completion;
	_completion = nil;
	_progress = nil;
	if (completion)
		completion(story, error);
	[TGStoryPostWatchers() removeObject:self];
}

- (void)applyFileUpdate:(NSDictionary *)file {
	if (!_progress || !_path.length)
		return;
	NSString *local = TGStoryString(TGStoryDict(file[@"local"])[@"path"]);
	if (![local isEqualToString:_path] &&
		![local.lastPathComponent isEqualToString:_path.lastPathComponent])
		return;

	NSDictionary *remote = TGStoryDict(file[@"remote"]);
	double total = [TGStoryNumber(file[@"expected_size"]) doubleValue];
	if (total <= 0)
		total = [TGStoryNumber(file[@"size"]) doubleValue];
	double sent = [TGStoryNumber(remote[@"uploaded_size"]) doubleValue];

	float fraction = 0.0f;
	if ([remote[@"is_uploading_completed"] boolValue])
		fraction = 1.0f;
	else if (total > 0)
		fraction = (float)(sent / total);
	if (fraction < 0.0f)
		fraction = 0.0f;
	if (fraction > 1.0f)
		fraction = 1.0f;

	[self armDeadline];
	_progress(fraction);
}

- (void)handleStoryUpdate:(NSNotification *)note {
	NSDictionary *update = TGStoryDict(note.object);
	NSString *type = TGStoryString(update[@"@type"]);

	if (TDUpdateKindForTypeName(type) == TDUpdateKindUpdateFile) {
		[self applyFileUpdate:TGStoryDict(update[@"file"])];
		return;
	}

	if (TDUpdateKindForTypeName(type) == TDUpdateKindUpdateStoryPostSucceeded) {
		if ([TGStoryNumber(update[@"old_story_id"]) integerValue] != _storyId)
			return;
		if (_progress)
			_progress(1.0f);
		[self finishWithStory:TGStoryPresentation([TDStory objectWithJSON:update[@"story"]]) error:nil];
		return;
	}

	if (TDUpdateKindForTypeName(type) == TDUpdateKindUpdateStoryPostFailed) {
		NSDictionary *story = TGStoryDict(update[@"story"]);
		if ([TGStoryNumber(story[@"id"]) integerValue] != _storyId)
			return;
		NSString *text = TGStoryErrorText(TGStoryString(TGStoryDict(update[@"error"])[@"message"]));
		NSString *typed = TGStoryString(TGStoryDict(update[@"error_type"])[@"@type"]);
		if (typed.length && TDCanPostStoryResultKindForTypeName(typed) != TDCanPostStoryResultKindCanPostStoryResultOk)
			text = TGStoryLimitReason(typed);
		[self finishWithStory:nil error:TGStoriesFailure(text)];
		return;
	}

	if (TDUpdateKindForTypeName(type) == TDUpdateKindUpdateStoryDeleted) {
		if ([TGStoryNumber(update[@"story_id"]) integerValue] != _storyId ||
			[TGStoryNumber(update[@"story_poster_chat_id"]) longLongValue] != _chatId)
			return;
		[self finishWithStory:nil error:TGStoriesFailure(TGStr_Story_PostError_Cancelled())];
		return;
	}

	if (TDUpdateKindForTypeName(type) == TDUpdateKindUpdateStory) {
		NSDictionary *story = TGStoryDict(update[@"story"]);
		if ([TGStoryNumber(story[@"id"]) integerValue] != _storyId ||
			[TGStoryNumber(story[@"poster_chat_id"]) longLongValue] != _chatId)
			return;
		if (![story[@"is_being_posted"] boolValue])
			[self finishWithStory:TGStoryPresentation([TDStory objectWithJSON:story]) error:nil];
	}
}

+ (void)cancelAllForAccountSwitch {
	NSArray *watchers = [TGStoryPostWatchers() copy];
	for (TGStoryPostWatcher *watcher in watchers)
		[watcher finishWithStory:nil error:TGStoriesFailure(TGStr_Story_PostError_AccountSwitched())];
}

@end

@interface TGClient (StoriesInternal)
- (void)postStoryContent:(TDInputStoryContent *)content
					path:(NSString *)path
				  asChat:(int64_t)chatId
				 caption:(NSString *)caption
				 privacy:(NSString *)privacy
				 userIds:(NSArray *)userIds
			activePeriod:(NSInteger)activePeriod
				   areas:(NSArray<TDInputStoryArea *> *)areas
			   toProfile:(BOOL)toProfile
				progress:(void (^)(float fraction))progress
			  completion:(void (^)(NSDictionary *story, TDError *error))completion;
- (NSArray *)flattenedStoryInteractions:(NSArray<TDStoryInteraction *> *)interactions;
- (void)completeStoryAlbum:(TDStoryAlbum *)album
					 error:(TDError *)error
				completion:(void (^)(NSDictionary *album, TDError *error))completion;
- (void)handleFoundStories:(TDFoundStories *)result
					 error:(TDError *)error
				completion:(void (^)(NSArray *stories, NSString *nextOffset, NSInteger total, TDError *error))completion;
- (void)storyOptionInteger:(NSString *)name
				completion:(void (^)(NSInteger value, TDError *error))completion;
@end

@implementation TGClient (Stories)

#pragma mark - active stories

- (void)loadActiveStoriesArchived:(BOOL)archived {
	[self sendFunction:[[TDLoadActiveStories alloc] initWithStoryList:TGStoryListFor(archived)]
		typedCompletion:nil];
}

- (void)activeStoriesForChat:(int64_t)chatId
				  completion:(void (^)(NSDictionary *, TDError *))completion {
	[self sendFunction:[[TDGetChatActiveStories alloc] initWithChatId:chatId]
		typedCompletion:^(TDChatActiveStories *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			if (!result.stories.count) {
				completion(nil, nil);
				return;
			}
			NSInteger maxRead = result.maxReadStoryId;
			BOOL unread = NO;
			NSMutableArray *stories = [NSMutableArray array];
			for (TDStoryInfo *info in result.stories) {
				if (info.storyId > maxRead)
					unread = YES;
				[stories addObject:@{
					@"id" : @(info.storyId),
					@"date" : @(info.date),
					@"closeFriends" : @(info.isForCloseFriends),
					@"isLive" : @(info.isLive),
				}];
			}
			BOOL archived = result.list.kind == TDStoryListKindStoryListArchive;
			completion(@{
				@"chatId" : @(result.chatId),
				@"order" : @(result.order),
				@"canBeArchived" : @(result.canBeArchived),
				@"maxReadStoryId" : @(maxRead),
				@"unread" : @(unread),
				@"archived" : @(archived),
				@"stories" : stories,
			}, nil);
		}];
}

- (void)setChat:(int64_t)chatId storiesArchived:(BOOL)archived {
	[self sendFunction:[[TDSetChatActiveStoriesList alloc] initWithChatId:chatId storyList:TGStoryListFor(archived)]
		typedCompletion:nil];
}

#pragma mark - viewing

- (void)storyWithId:(NSInteger)storyId
			 inChat:(int64_t)chatId
		 completion:(void (^)(NSDictionary *, TDError *))completion {
	[self sendFunction:[[TDGetStory alloc] initWithStoryPosterChatId:chatId storyId:(int32_t)storyId onlyLocal:NO]
		typedCompletion:^(TDStory *story, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion(TGStoryPresentation(story), nil);
		}];
}

- (void)openStory:(NSInteger)storyId inChat:(int64_t)chatId {
	[self sendFunction:[[TDOpenStory alloc] initWithStoryPosterChatId:chatId storyId:(int32_t)storyId]
		typedCompletion:nil];
}

- (void)closeStory:(NSInteger)storyId inChat:(int64_t)chatId {
	[self sendFunction:[[TDCloseStory alloc] initWithStoryPosterChatId:chatId storyId:(int32_t)storyId]
		typedCompletion:nil];
}

- (void)markStoryRead:(NSInteger)storyId inChat:(int64_t)chatId {
	[self openStory:storyId inChat:chatId];
	[self closeStory:storyId inChat:chatId];
}

#pragma mark - interactions

- (void)storyReactionsWithLimit:(NSInteger)limit
					 completion:(void (^)(NSArray *, TDError *))completion {
	NSInteger rowSize = limit > 0 && limit < 8 ? limit : 8;
	[self sendFunction:[[TDGetStoryAvailableReactions alloc] initWithRowSize:(int32_t)rowSize]
		typedCompletion:^(TDAvailableReactions *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			NSMutableArray *out = [NSMutableArray array];
			NSArray *groups = @[ result.topReactions, result.recentReactions, result.popularReactions ];
			for (NSArray *group in groups) {
				for (TDAvailableReaction *entry in group) {
					NSString *emoji = TGStoryReactionEmojiOf(entry.type);
					if (!emoji.length || [out containsObject:emoji])
						continue;
					[out addObject:emoji];
					if (limit > 0 && (NSInteger)out.count >= limit) {
						completion(out, nil);
						return;
					}
				}
			}
			completion(out, nil);
		}];
}

- (void)reactToStory:(NSInteger)storyId
			  inChat:(int64_t)chatId
			   emoji:(NSString *)emoji {
	TDReactionType *reaction = nil;
	if (emoji.length)
		reaction = [[TDReactionTypeEmoji alloc] initWithEmoji:emoji];
	[self sendFunction:[[TDSetStoryReaction alloc] initWithStoryPosterChatId:chatId
																	 storyId:(int32_t)storyId
																reactionType:reaction
													   updateRecentReactions:YES]
		typedCompletion:nil];
}

- (NSArray *)flattenedStoryInteractions:(NSArray<TDStoryInteraction *> *)interactions {
	NSMutableArray *out = [NSMutableArray array];
	for (TDStoryInteraction *one in interactions) {
		int64_t actorId = TGStorySenderIdOf(one.actorId);
		NSString *kind = @"view";
		switch (one.type.kind) {
			case TDStoryInteractionTypeKindStoryInteractionTypeForward:
				kind = @"forward";
				break;
			case TDStoryInteractionTypeKindStoryInteractionTypeRepost:
				kind = @"repost";
				break;
			default:
				break;
		}
		TDReactionType *reaction = [one.type isKindOfClass:[TDStoryInteractionTypeView class]]
			? ((TDStoryInteractionTypeView *)one.type).chosenReactionType : nil;
		[out addObject:@{
			@"id" : @(actorId),
			@"name" : TGStorySenderName(self, actorId),
			@"date" : @(one.interactionDate),
			@"emoji" : TGStoryReactionEmojiOf(reaction),
			@"kind" : kind,
			@"blocked" : @(one.blockList != nil),
		}];
	}
	return out;
}

- (void)viewersOfStory:(NSInteger)storyId
			  sortMode:(TGStoryViewerSortMode)sortMode
				offset:(NSString *)offset
				 limit:(NSInteger)limit
			completion:(void (^)(NSArray *, NSString *, NSInteger, TDError *))completion {
	__weak typeof(self) weakSelf = self;
	[self sendFunction:[[TDGetStoryInteractions alloc] initWithStoryId:(int32_t)storyId
																  query:@""
														   onlyContacts:NO
														 preferForwards:sortMode == TGStoryViewerSortReposts
													 preferWithReaction:sortMode == TGStoryViewerSortReactions
																 offset:TGStoryText(offset)
																  limit:TGStoryPageLimit(limit, 20)]
		typedCompletion:^(TDStoryInteractions *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, nil, 0, error);
				return;
			}
			completion([weakSelf flattenedStoryInteractions:result.interactions],
				result.nextOffset, result.totalCount, nil);
		}];
}

- (void)viewersOfStory:(NSInteger)storyId
				inChat:(int64_t)chatId
			  sortMode:(TGStoryViewerSortMode)sortMode
				offset:(NSString *)offset
				 limit:(NSInteger)limit
			completion:(void (^)(NSArray *, NSString *, NSInteger, TDError *))completion {
	__weak typeof(self) weakSelf = self;
	[self sendFunction:[[TDGetChatStoryInteractions alloc] initWithStoryPosterChatId:chatId
																			 storyId:(int32_t)storyId
																		reactionType:nil
																	  preferForwards:sortMode == TGStoryViewerSortReposts
																			  offset:TGStoryText(offset)
																			   limit:TGStoryPageLimit(limit, 20)]
		typedCompletion:^(TDStoryInteractions *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, nil, 0, error);
				return;
			}
			completion([weakSelf flattenedStoryInteractions:result.interactions],
				result.nextOffset, result.totalCount, nil);
		}];
}

- (void)replyToStory:(NSInteger)storyId
			  inChat:(int64_t)chatId
				text:(NSString *)text {
	[self replyToStory:storyId inChat:chatId text:text completion:nil];
}

- (void)replyToStory:(NSInteger)storyId
			  inChat:(int64_t)chatId
				text:(NSString *)text
		  completion:(void (^)(TDError *))completion {
	if (!text.length) {
		if (completion)
			completion(TGStoriesFailure(TGStr_Story_PostError_NothingToPost()));
		return;
	}
	TDInputMessageText *content = [[TDInputMessageText alloc]
		initWithText:[[TDFormattedText alloc] initWithText:text entities:@[]]
	   linkPreviewOptions:nil
				clearDraft:NO];
	TDInputMessageReplyToStory *reply = [[TDInputMessageReplyToStory alloc] initWithStoryPosterChatId:chatId
																							  storyId:(int32_t)storyId];
	[self sendFunction:[[TDSendMessage alloc] initWithChatId:chatId
													 topicId:nil
													 replyTo:reply
													 options:nil
												 replyMarkup:nil
										 inputMessageContent:content]
		typedCompletion:^(TDMessage *message, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)publicForwardsOfStory:(NSInteger)storyId
					   inChat:(int64_t)chatId
					   offset:(NSString *)offset
						limit:(NSInteger)limit
				   completion:(void (^)(NSArray *, NSString *, TDError *))completion {
	[self sendFunction:[[TDGetStoryPublicForwards alloc] initWithStoryPosterChatId:chatId
																		   storyId:(int32_t)storyId
																			offset:TGStoryText(offset)
																			 limit:TGStoryPageLimit(limit, 20)]
		typedCompletion:^(TDPublicForwards *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, nil, error);
				return;
			}
			NSMutableArray *out = [NSMutableArray array];
			for (TDPublicForward *forward in result.forwards) {
				if (forward.kind == TDPublicForwardKindPublicForwardStory) {
					NSDictionary *story = TGStoryPresentation(((TDPublicForwardStory *)forward).story);
					if (!story)
						continue;
					[out addObject:@{
						@"chatId" : story[@"chatId"],
						@"title" : @"",
						@"date" : story[@"date"],
						@"isStory" : @YES,
						@"storyId" : story[@"id"],
					}];
					continue;
				}
				TDMessage *message = ((TDPublicForwardMessage *)forward).message;
				if (!message)
					continue;
				[out addObject:@{
					@"chatId" : @(message.chatId),
					@"title" : @"",
					@"date" : @(message.date),
					@"isStory" : @NO,
				}];
			}
			completion(out, result.nextOffset, nil);
		}];
}

#pragma mark - posting

- (void)canPostStoryAsChat:(int64_t)chatId
				completion:(void (^)(BOOL, NSString *, TDError *))completion {
	[self sendFunction:[[TDCanPostStory alloc] initWithChatId:chatId]
		typedCompletion:^(TDCanPostStoryResult *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(NO, nil, error);
				return;
			}
			if (result.kind == TDCanPostStoryResultKindCanPostStoryResultOk) {
				completion(YES, nil, nil);
				return;
			}
			completion(NO, TGStoryLimitReason(result.typeName), nil);
		}];
}

- (void)chatsToPostStoriesWithCompletion:(void (^)(NSArray *, TDError *))completion {
	__weak typeof(self) weakSelf = self;
	[self sendFunction:[[TDGetChatsToPostStories alloc] init]
		typedCompletion:^(TDChats *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			NSMutableArray *out = [NSMutableArray array];
			for (NSNumber *chatId in result.chatIds) {
				NSString *title = TGStorySenderName(weakSelf, chatId.longLongValue);
				[out addObject:@{@"id" : chatId, @"title" : title}];
			}
			completion(out, nil);
		}];
}

- (void)postStoryContent:(TDInputStoryContent *)content
					path:(NSString *)path
				  asChat:(int64_t)chatId
				 caption:(NSString *)caption
				 privacy:(NSString *)privacy
				 userIds:(NSArray *)userIds
			activePeriod:(NSInteger)activePeriod
				   areas:(NSArray<TDInputStoryArea *> *)areas
			   toProfile:(BOOL)toProfile
				progress:(void (^)(float))progress
			  completion:(void (^)(NSDictionary *, TDError *))completion {
	if (!path.length || !content) {
		if (completion)
			completion(nil, TGStoriesFailure(TGStr_Story_PostError_NothingToPost()));
		return;
	}
	if (![[NSFileManager defaultManager] fileExistsAtPath:path]) {
		if (completion)
			completion(nil, TGStoriesFailure(TGStr_Story_PostError_FileMissing()));
		return;
	}

	int32_t period = (int32_t)activePeriod;
	if (period != TGStoryPeriodSixHours && period != TGStoryPeriodTwelveHours &&
		period != TGStoryPeriodDay && period != TGStoryPeriodTwoDays)
		period = TGStoryPeriodDay;

	if (progress)
		progress(0.0f);

	[self sendFunction:[[TDPostStory alloc] initWithChatId:chatId
												   content:content
													 areas:[[TDInputStoryAreas alloc] initWithAreas:TGStoryArray(areas)]
												   caption:[[TDFormattedText alloc] initWithText:TGStoryText(caption) entities:@[]]
											privacySettings:TGStoryPrivacySettingsFor(privacy, userIds)
												  albumIds:@[]
											  activePeriod:period
										   fromStoryFullId:nil
										isPostedToChatPage:toProfile
											protectContent:NO]
		typedCompletion:^(TDStory *temporary, TDError *error) {
			if (error) {
				if (completion)
					completion(nil, error);
				return;
			}
			if (temporary.identifier == 0) {
				if (completion)
					completion(nil, TGStoriesFailure(TGStr_Story_PostError_NotAccepted()));
				return;
			}
			if (!temporary.isBeingPosted) {
				if (progress)
					progress(1.0f);
				if (completion)
					completion(TGStoryPresentation(temporary), nil);
				return;
			}
			[TGStoryPostWatcher watchChat:chatId
								  storyId:temporary.identifier
									 path:path
								 progress:progress
							   completion:completion];
		}];
}

- (void)postPhotoStoryAtPath:(NSString *)path
					  asChat:(int64_t)chatId
					 caption:(NSString *)caption
					 privacy:(NSString *)privacy
					 userIds:(NSArray *)userIds
				   toProfile:(BOOL)toProfile
				  completion:(void (^)(NSDictionary *, TDError *))completion {
	[self postPhotoStoryAtPath:path
						asChat:chatId
					   caption:caption
					   privacy:privacy
					   userIds:userIds
				  activePeriod:TGStoryPeriodDay
						 areas:nil
					 toProfile:toProfile
					  progress:nil
					completion:completion];
}

- (void)postPhotoStoryAtPath:(NSString *)path
					  asChat:(int64_t)chatId
					 caption:(NSString *)caption
					 privacy:(NSString *)privacy
					 userIds:(NSArray *)userIds
				activePeriod:(NSInteger)activePeriod
					   areas:(NSArray<TDInputStoryArea *> *)areas
				   toProfile:(BOOL)toProfile
					progress:(void (^)(float))progress
				  completion:(void (^)(NSDictionary *, TDError *))completion {
	[self postStoryContent:TGStoryPhotoInputContent(path)
					  path:path
					asChat:chatId
				   caption:caption
				   privacy:privacy
				   userIds:userIds
			  activePeriod:activePeriod
					 areas:areas
				 toProfile:toProfile
				  progress:progress
				completion:completion];
}

- (void)postVideoStoryAtPath:(NSString *)path
					duration:(double)duration
					  asChat:(int64_t)chatId
					 caption:(NSString *)caption
					 privacy:(NSString *)privacy
					 userIds:(NSArray *)userIds
				activePeriod:(NSInteger)activePeriod
					   areas:(NSArray<TDInputStoryArea *> *)areas
				   toProfile:(BOOL)toProfile
					progress:(void (^)(float))progress
				  completion:(void (^)(NSDictionary *, TDError *))completion {
	[self postStoryContent:TGStoryVideoInputContent(path, duration)
					  path:path
					asChat:chatId
				   caption:caption
				   privacy:privacy
				   userIds:userIds
			  activePeriod:activePeriod
					 areas:areas
				 toProfile:toProfile
				  progress:progress
				completion:completion];
}

- (void)repostStory:(NSInteger)storyId
		   fromChat:(int64_t)fromChatId
			 asChat:(int64_t)chatId
			caption:(NSString *)caption
			privacy:(NSString *)privacy
		 completion:(void (^)(NSDictionary *, TDError *))completion {
	[self storyWithId:storyId inChat:fromChatId completion:^(NSDictionary *source, TDError *sourceError) {
		if (sourceError) {
			if (completion)
				completion(nil, sourceError);
			return;
		}
		TDInputStoryContent *content = TGStoryRepostInputContent(source);
		if (!content) {
			if (completion)
				completion(nil, TGStoriesFailure(TGStr_Story_PostError_RepostUnavailable()));
			return;
		}
		[self sendFunction:[[TDPostStory alloc] initWithChatId:chatId
													   content:content
														 areas:[[TDInputStoryAreas alloc] initWithAreas:@[]]
													   caption:[[TDFormattedText alloc] initWithText:TGStoryText(caption) entities:@[]]
												privacySettings:TGStoryPrivacySettingsFor(privacy, nil)
													  albumIds:@[]
												  activePeriod:86400
											   fromStoryFullId:[[TDStoryFullId alloc] initWithPosterChatId:fromChatId
																								   storyId:(int32_t)storyId]
											isPostedToChatPage:NO
												protectContent:NO]
			typedCompletion:^(TDStory *story, TDError *error) {
				if (!completion)
					return;
				if (error) {
					completion(nil, error);
					return;
				}
				completion(TGStoryPresentation(story), nil);
			}];
	}];
}

- (void)editStory:(NSInteger)storyId
		   inChat:(int64_t)chatId
		  caption:(NSString *)caption {
	[self editStory:storyId inChat:chatId caption:caption completion:nil];
}

- (void)editStory:(NSInteger)storyId
		   inChat:(int64_t)chatId
		  caption:(NSString *)caption
	   completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDEditStory alloc] initWithStoryPosterChatId:chatId
															  storyId:(int32_t)storyId
															  content:nil
																areas:nil
															  caption:[[TDFormattedText alloc] initWithText:TGStoryText(caption) entities:@[]]]
		typedCompletion:^(__unused TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)editStory:(NSInteger)storyId
		   inChat:(int64_t)chatId
		photoPath:(NSString *)path
		  caption:(NSString *)caption {
	[self editStory:storyId inChat:chatId photoPath:path caption:caption completion:nil];
}

- (void)editStory:(NSInteger)storyId
		   inChat:(int64_t)chatId
		photoPath:(NSString *)path
		  caption:(NSString *)caption
	   completion:(void (^)(TDError *))completion {
	if (!path.length) {
		[self editStory:storyId inChat:chatId caption:caption completion:completion];
		return;
	}
	[self sendFunction:[[TDEditStory alloc] initWithStoryPosterChatId:chatId
															  storyId:(int32_t)storyId
															  content:TGStoryPhotoInputContent(path)
																areas:nil
															  caption:[[TDFormattedText alloc] initWithText:TGStoryText(caption) entities:@[]]]
		typedCompletion:^(__unused TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)deleteStory:(NSInteger)storyId inChat:(int64_t)chatId {
	[self deleteStory:storyId inChat:chatId completion:nil];
}

- (void)deleteStory:(NSInteger)storyId
			 inChat:(int64_t)chatId
		 completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDDeleteStory alloc] initWithStoryPosterChatId:chatId storyId:(int32_t)storyId]
		typedCompletion:^(__unused TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

#pragma mark - area placement helpers

- (TDInputStoryArea *)inputStoryAreaWithKind:(NSString *)kind
									xPercent:(double)xPercent
									yPercent:(double)yPercent
								widthPercent:(double)widthPercent
							   heightPercent:(double)heightPercent
									latitude:(double)latitude
								   longitude:(double)longitude
										 url:(NSString *)url
									  chatId:(int64_t)areaChatId
								   messageId:(int64_t)areaMessageId
								reactionEmoji:(NSString *)reactionEmoji {
	return TGStoryInputArea(kind, xPercent, yPercent, widthPercent, heightPercent, latitude, longitude, url, areaChatId, areaMessageId, reactionEmoji);
}

- (void)storyOptionInteger:(NSString *)name
				completion:(void (^)(NSInteger, TDError *))completion {
	[self sendFunction:[[TDGetOption alloc] initWithName:name]
		typedCompletion:^(TDOptionValue *value, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(0, error);
				return;
			}
			if (value.kind != TDOptionValueKindOptionValueInteger) {
				completion(0, TGStoriesFailure(TGStr_Error_RequestDidNotFinish()));
				return;
			}
			completion((NSInteger)((TDOptionValueInteger *)value).value, nil);
		}];
}

- (void)storyLinkAreaCountMaxWithCompletion:(void (^)(NSInteger, TDError *))completion {
	[self storyOptionInteger:@"story_link_area_count_max" completion:completion];
}

- (void)storyReactionAreaCountMaxWithCompletion:(void (^)(NSInteger, TDError *))completion {
	[self storyOptionInteger:@"story_suggested_reaction_area_count_max" completion:completion];
}

- (void)messageCanBeSharedInStory:(int64_t)messageId
						   inChat:(int64_t)chatId
					   completion:(void (^)(BOOL, TDError *))completion {
	if (!completion)
		return;
	if (!chatId || !messageId) {
		completion(NO, TGStoriesFailure(TGStr_Error_RequestDidNotFinish()));
		return;
	}
	[self sendFunction:[[TDGetMessageProperties alloc] initWithChatId:chatId messageId:messageId]
		typedCompletion:^(TDMessageProperties *properties, TDError *error) {
			if (error) {
				completion(NO, error);
				return;
			}
			completion(properties.canBeSharedInStory, nil);
		}];
}

#pragma mark - privacy

- (void)setStory:(NSInteger)storyId
		 privacy:(NSString *)privacy
		 userIds:(NSArray *)userIds {
	[self setStory:storyId privacy:privacy userIds:userIds completion:nil];
}

- (void)setStory:(NSInteger)storyId
		 privacy:(NSString *)privacy
		 userIds:(NSArray *)userIds
	  completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDSetStoryPrivacySettings alloc] initWithStoryId:(int32_t)storyId
														  privacySettings:TGStoryPrivacySettingsFor(privacy, userIds)]
		typedCompletion:^(__unused TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)hiddenStoryPostersWithCompletion:(void (^)(NSArray *, TDError *))completion {
	__weak typeof(self) weakSelf = self;
	[self sendFunction:[[TDGetBlockedMessageSenders alloc] initWithBlockList:[[TDBlockListStories alloc] init]
																	  offset:0
																	   limit:100]
		typedCompletion:^(TDMessageSenders *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			NSMutableArray *out = [NSMutableArray array];
			for (TDMessageSender *sender in result.senders) {
				int64_t senderId = TGStorySenderIdOf(sender);
				if (!senderId)
					continue;
				BOOL isChat = sender.kind == TDMessageSenderKindMessageSenderChat;
				[out addObject:@{
					@"id" : @(senderId),
					@"isChat" : @(isChat),
					@"name" : TGStorySenderName(weakSelf, senderId),
				}];
			}
			completion(out, nil);
		}];
}

- (void)setUser:(int64_t)userId storiesHidden:(BOOL)hidden {
	[self setUser:userId storiesHidden:hidden completion:nil];
}

- (void)setUser:(int64_t)userId
	storiesHidden:(BOOL)hidden
	   completion:(void (^)(TDError *))completion {
	[self setStorySender:userId isChat:NO storiesHidden:hidden completion:completion];
}

- (void)setStorySender:(int64_t)senderId
				 isChat:(BOOL)isChat
		  storiesHidden:(BOOL)hidden
			 completion:(void (^)(TDError *))completion {
	TDBlockList *blockList = nil;
	if (hidden)
		blockList = [[TDBlockListStories alloc] init];
	[self sendFunction:[[TDSetMessageSenderBlockList alloc] initWithSenderId:TGStorySenderFor(isChat, senderId)
																  blockList:blockList]
		typedCompletion:^(__unused TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

#pragma mark - archive and profile

- (void)archivedStoriesInChat:(int64_t)chatId
				  fromStoryId:(NSInteger)fromStoryId
						limit:(NSInteger)limit
				   completion:(void (^)(NSArray *, NSInteger, TDError *))completion {
	[self sendFunction:[[TDGetChatArchivedStories alloc] initWithChatId:chatId
															fromStoryId:(int32_t)fromStoryId
																  limit:TGStoryPageLimit(limit, 30)]
		typedCompletion:^(TDStories *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, 0, error);
				return;
			}
			completion(TGStoriesPresentation(result.stories), result.totalCount, nil);
		}];
}

- (void)profileStoriesInChat:(int64_t)chatId
				 fromStoryId:(NSInteger)fromStoryId
					   limit:(NSInteger)limit
				  completion:(void (^)(NSArray *, NSArray *, NSInteger, TDError *))completion {
	[self sendFunction:[[TDGetChatPostedToChatPageStories alloc] initWithChatId:chatId
																	fromStoryId:(int32_t)fromStoryId
																		  limit:TGStoryPageLimit(limit, 30)]
		typedCompletion:^(TDStories *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, nil, 0, error);
				return;
			}
			completion(TGStoriesPresentation(result.stories),
				result.pinnedStoryIds, result.totalCount, nil);
		}];
}

- (void)setStory:(NSInteger)storyId inChat:(int64_t)chatId onProfile:(BOOL)onProfile {
	[self setStory:storyId inChat:chatId onProfile:onProfile completion:nil];
}

- (void)setStory:(NSInteger)storyId
		  inChat:(int64_t)chatId
	   onProfile:(BOOL)onProfile
	  completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDToggleStoryIsPostedToChatPage alloc] initWithStoryPosterChatId:chatId
																				  storyId:(int32_t)storyId
																	   isPostedToChatPage:onProfile]
		typedCompletion:^(__unused TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)setPinnedStories:(NSArray *)storyIds inChat:(int64_t)chatId {
	[self setPinnedStories:storyIds inChat:chatId completion:nil];
}

- (void)setPinnedStories:(NSArray *)storyIds
				   inChat:(int64_t)chatId
			   completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDSetChatPinnedStories alloc] initWithChatId:chatId storyIds:TGStoryIdList(storyIds)]
		typedCompletion:^(__unused TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

#pragma mark - albums

- (void)storyAlbumsInChat:(int64_t)chatId completion:(void (^)(NSArray *, TDError *))completion {
	[self sendFunction:[[TDGetChatStoryAlbums alloc] initWithChatId:chatId]
		typedCompletion:^(TDStoryAlbums *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			NSMutableArray *out = [NSMutableArray array];
			for (TDStoryAlbum *album in result.albums) {
				NSDictionary *flat = TGStoryAlbumPresentation(album);
				if (flat)
					[out addObject:flat];
			}
			completion(out, nil);
		}];
}

- (void)completeStoryAlbum:(TDStoryAlbum *)album
					 error:(TDError *)error
				completion:(void (^)(NSDictionary *, TDError *))completion {
	if (!completion)
		return;
	if (error) {
		completion(nil, error);
		return;
	}
	NSDictionary *flat = TGStoryAlbumPresentation(album);
	if (!flat) {
		completion(nil, TGStoriesFailure(TGStr_Error_RequestDidNotFinish()));
		return;
	}
	completion(flat, nil);
}

- (void)createStoryAlbumInChat:(int64_t)chatId
						  name:(NSString *)name
					  storyIds:(NSArray *)storyIds
					completion:(void (^)(NSDictionary *, TDError *))completion {
	[self sendFunction:[[TDCreateStoryAlbum alloc] initWithStoryPosterChatId:chatId
																		name:TGStoryText(name)
																	storyIds:TGStoryIdList(storyIds)]
		typedCompletion:^(TDStoryAlbum *album, TDError *error) {
			[self completeStoryAlbum:album error:error completion:completion];
		}];
}

- (void)renameStoryAlbum:(NSInteger)albumId
				  inChat:(int64_t)chatId
					name:(NSString *)name
			  completion:(void (^)(NSDictionary *, TDError *))completion {
	[self sendFunction:[[TDSetStoryAlbumName alloc] initWithChatId:chatId
													  storyAlbumId:(int32_t)albumId
															  name:TGStoryText(name)]
		typedCompletion:^(TDStoryAlbum *album, TDError *error) {
			[self completeStoryAlbum:album error:error completion:completion];
		}];
}

- (void)deleteStoryAlbum:(NSInteger)albumId inChat:(int64_t)chatId {
	[self deleteStoryAlbum:albumId inChat:chatId completion:nil];
}

- (void)deleteStoryAlbum:(NSInteger)albumId
				   inChat:(int64_t)chatId
			   completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDDeleteStoryAlbum alloc] initWithChatId:chatId storyAlbumId:(int32_t)albumId]
		typedCompletion:^(__unused TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)reorderStoryAlbums:(NSArray *)albumIds inChat:(int64_t)chatId {
	[self reorderStoryAlbums:albumIds inChat:chatId completion:nil];
}

- (void)reorderStoryAlbums:(NSArray *)albumIds
					 inChat:(int64_t)chatId
				 completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDReorderStoryAlbums alloc] initWithChatId:chatId storyAlbumIds:TGStoryIdList(albumIds)]
		typedCompletion:^(__unused TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)storiesInAlbum:(NSInteger)albumId
				inChat:(int64_t)chatId
				offset:(NSInteger)offset
				 limit:(NSInteger)limit
			completion:(void (^)(NSArray *, NSInteger, TDError *))completion {
	[self sendFunction:[[TDGetStoryAlbumStories alloc] initWithChatId:chatId
														 storyAlbumId:(int32_t)albumId
															   offset:(int32_t)offset
																limit:TGStoryPageLimit(limit, 30)]
		typedCompletion:^(TDStories *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, 0, error);
				return;
			}
			completion(TGStoriesPresentation(result.stories), result.totalCount, nil);
		}];
}

- (void)addStories:(NSArray *)storyIds
		   toAlbum:(NSInteger)albumId
			inChat:(int64_t)chatId
		completion:(void (^)(NSDictionary *, TDError *))completion {
	[self sendFunction:[[TDAddStoryAlbumStories alloc] initWithChatId:chatId
														 storyAlbumId:(int32_t)albumId
															 storyIds:TGStoryIdList(storyIds)]
		typedCompletion:^(TDStoryAlbum *album, TDError *error) {
			[self completeStoryAlbum:album error:error completion:completion];
		}];
}

- (void)removeStories:(NSArray *)storyIds
			fromAlbum:(NSInteger)albumId
			   inChat:(int64_t)chatId
		   completion:(void (^)(NSDictionary *, TDError *))completion {
	[self sendFunction:[[TDRemoveStoryAlbumStories alloc] initWithChatId:chatId
															storyAlbumId:(int32_t)albumId
																storyIds:TGStoryIdList(storyIds)]
		typedCompletion:^(TDStoryAlbum *album, TDError *error) {
			[self completeStoryAlbum:album error:error completion:completion];
		}];
}

- (void)reorderStories:(NSArray *)storyIds
			   inAlbum:(NSInteger)albumId
				inChat:(int64_t)chatId
			completion:(void (^)(NSDictionary *, TDError *))completion {
	[self sendFunction:[[TDReorderStoryAlbumStories alloc] initWithChatId:chatId
															 storyAlbumId:(int32_t)albumId
																 storyIds:TGStoryIdList(storyIds)]
		typedCompletion:^(TDStoryAlbum *album, TDError *error) {
			[self completeStoryAlbum:album error:error completion:completion];
		}];
}

#pragma mark - search and links

- (void)handleFoundStories:(TDFoundStories *)result
					 error:(TDError *)error
				completion:(void (^)(NSArray *, NSString *, NSInteger, TDError *))completion {
	if (!completion)
		return;
	if (error) {
		completion(nil, nil, 0, error);
		return;
	}
	completion(TGStoriesPresentation(result.stories), result.nextOffset, result.totalCount, nil);
}

- (void)searchStoriesWithTag:(NSString *)tag
				posterChatId:(int64_t)posterChatId
					  offset:(NSString *)offset
					   limit:(NSInteger)limit
				  completion:(void (^)(NSArray *, NSString *, NSInteger, TDError *))completion {
	[self sendFunction:[[TDSearchPublicStoriesByTag alloc] initWithStoryPosterChatId:posterChatId
																				 tag:TGStoryText(tag)
																			  offset:TGStoryText(offset)
																			   limit:TGStoryPageLimit(limit, 20)]
		typedCompletion:^(TDFoundStories *result, TDError *error) {
			[self handleFoundStories:result error:error completion:completion];
		}];
}

- (void)searchStoriesAtVenueProvider:(NSString *)provider
							 venueId:(NSString *)venueId
							  offset:(NSString *)offset
							   limit:(NSInteger)limit
						  completion:(void (^)(NSArray *, NSString *, NSInteger, TDError *))completion {
	[self sendFunction:[[TDSearchPublicStoriesByVenue alloc] initWithVenueProvider:TGStoryText(provider)
																			venueId:TGStoryText(venueId)
																			 offset:TGStoryText(offset)
																			  limit:TGStoryPageLimit(limit, 20)]
		typedCompletion:^(TDFoundStories *result, TDError *error) {
			[self handleFoundStories:result error:error completion:completion];
		}];
}

- (void)searchStoriesAtCountryCode:(NSString *)countryCode
							 state:(NSString *)state
							  city:(NSString *)city
							street:(NSString *)street
							offset:(NSString *)offset
							 limit:(NSInteger)limit
						completion:(void (^)(NSArray *, NSString *, NSInteger, TDError *))completion {
	TDLocationAddress *address = [[TDLocationAddress alloc] initWithCountryCode:TGStoryText(countryCode)
																		  state:TGStoryText(state)
																		   city:TGStoryText(city)
																		 street:TGStoryText(street)];
	[self sendFunction:[[TDSearchPublicStoriesByLocation alloc] initWithAddress:address
																		 offset:TGStoryText(offset)
																		  limit:TGStoryPageLimit(limit, 20)]
		typedCompletion:^(TDFoundStories *result, TDError *error) {
			[self handleFoundStories:result error:error completion:completion];
		}];
}

- (void)resolveStoryLink:(NSString *)link
			  completion:(void (^)(int64_t, NSInteger, TDError *))completion {
	if (!link.length) {
		if (completion)
			completion(0, 0, TGStoriesFailure(TGStr_Error_RequestDidNotFinish()));
		return;
	}
	[self sendFunction:[[TDGetInternalLinkType alloc] initWithLink:link]
		typedCompletion:^(TDInternalLinkType *type, TDError *error) {
			if (error) {
				if (completion)
					completion(0, 0, error);
				return;
			}
			if (type.kind != TDInternalLinkTypeKindInternalLinkTypeStory) {
				if (completion)
					completion(0, 0, TGStoriesFailure(TGStr_Error_RequestDidNotFinish()));
				return;
			}
			TDInternalLinkTypeStory *story = (TDInternalLinkTypeStory *)type;
			int32_t storyId = story.storyId;
			[self sendFunction:[[TDSearchPublicChat alloc] initWithUsername:story.storyPosterUsername]
				typedCompletion:^(TDChat *chat, TDError *chatError) {
					if (!completion)
						return;
					if (chatError) {
						completion(0, 0, chatError);
						return;
					}
					completion(chat.identifier, storyId, nil);
				}];
		}];
}

#pragma mark - stealth mode and statistics

- (void)activateStoryStealthModeWithCompletion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDActivateStoryStealthMode alloc] init]
		typedCompletion:^(__unused TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)statisticsForStory:(NSInteger)storyId
					inChat:(int64_t)chatId
					isDark:(BOOL)isDark
				completion:(void (^)(NSArray *, TDError *))completion {
	[self sendFunction:[[TDGetStoryStatistics alloc] initWithChatId:chatId storyId:(int32_t)storyId isDark:isDark]
		typedCompletion:^(TDStoryStatistics *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			NSMutableArray *graphs = [NSMutableArray array];
			NSDictionary *interaction = TGStoryGraphEntry(@"story_interaction_graph", TGStr_Stats_ViewsAndShares(),
				result.storyInteractionGraph);
			if (interaction)
				[graphs addObject:interaction];
			NSDictionary *reaction = TGStoryGraphEntry(@"story_reaction_graph", @"Reactions",
				result.storyReactionGraph);
			if (reaction)
				[graphs addObject:reaction];
			completion(graphs, nil);
		}];
}

- (void)editStoryCover:(NSInteger)storyId
				 inChat:(int64_t)chatId
	coverFrameTimestamp:(double)timestamp
			 completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDEditStoryCover alloc] initWithStoryPosterChatId:chatId
																   storyId:(int32_t)storyId
													   coverFrameTimestamp:timestamp]
		typedCompletion:^(__unused TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

#pragma mark - reporting and notifications

- (void)reportStory:(NSInteger)storyId
			 inChat:(int64_t)chatId
		   optionId:(NSString *)optionId
			   text:(NSString *)text
		 completion:(void (^)(NSDictionary *, TDError *))completion {
	NSData *option = TGBase64Decode(TGStoryText(optionId));
	if (!option) {
		if (completion)
			completion(nil, TGStoriesFailure(TGStr_Error_RequestDidNotFinish()));
		return;
	}
	[self sendFunction:[[TDReportStory alloc] initWithStoryPosterChatId:chatId
																 storyId:(int32_t)storyId
																optionId:option
																	text:TGStoryText(text)]
		typedCompletion:^(TDReportStoryResult *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			if (result.kind == TDReportStoryResultKindReportStoryResultOk) {
				completion(@{@"status" : @"ok"}, nil);
				return;
			}
			if (result.kind == TDReportStoryResultKindReportStoryResultOptionRequired) {
				TDReportStoryResultOptionRequired *required = (TDReportStoryResultOptionRequired *)result;
				NSMutableArray *options = [NSMutableArray array];
				for (TDReportOption *option in required.options) {
					[options addObject:@{
						@"id" : TGBase64Encode(option.identifier),
						@"text" : option.text ?: @"",
					}];
				}
				completion(@{
					@"status" : @"option",
					@"title" : required.title ?: @"",
					@"options" : options,
				}, nil);
				return;
			}
			if (result.kind == TDReportStoryResultKindReportStoryResultTextRequired) {
				TDReportStoryResultTextRequired *textRequired = (TDReportStoryResultTextRequired *)result;
				completion(@{
					@"status" : @"text",
					@"optionId" : TGBase64Encode(textRequired.optionId),
					@"optional" : @(textRequired.isOptional),
				}, nil);
				return;
			}
			completion(nil, TGStoriesFailure(TGStr_Error_RequestDidNotFinish()));
		}];
}

- (void)setChat:(int64_t)chatId storiesMuted:(BOOL)muted {
	[self setChat:chatId storiesMuted:muted completion:nil];
}

- (void)setChat:(int64_t)chatId
   storiesMuted:(BOOL)muted
	 completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDGetChat alloc] initWithChatId:chatId]
		typedCompletion:^(TDChat *chat, TDError *error) {
			if (error) {
				if (completion)
					completion(error);
				return;
			}
			if (!chat.notificationSettings) {
				if (completion)
					completion(TGStoriesFailure(TGStr_Error_RequestDidNotFinish()));
				return;
			}
			TDChatNotificationSettings *current = chat.notificationSettings;
			TDChatNotificationSettings *updated = [[TDChatNotificationSettings alloc] initWithUseDefaultMuteFor:current.useDefaultMuteFor muteFor:current.muteFor useDefaultSound:current.useDefaultSound soundId:current.soundId useDefaultShowPreview:current.useDefaultShowPreview showPreview:current.showPreview useDefaultMuteStories:NO muteStories:muted useDefaultStorySound:current.useDefaultStorySound storySoundId:current.storySoundId useDefaultShowStoryPoster:current.useDefaultShowStoryPoster showStoryPoster:current.showStoryPoster useDefaultDisablePinnedMessageNotifications:current.useDefaultDisablePinnedMessageNotifications disablePinnedMessageNotifications:current.disablePinnedMessageNotifications useDefaultDisableMentionNotifications:current.useDefaultDisableMentionNotifications disableMentionNotifications:current.disableMentionNotifications];
			[self sendFunction:[[TDSetChatNotificationSettings alloc] initWithChatId:chatId
																notificationSettings:updated]
				typedCompletion:^(__unused TDOk *ok, TDError *setError) {
					if (completion)
						completion(setError);
				}];
		}];
}

- (void)storyNotificationExceptionsWithCompletion:(void (^)(NSArray *, TDError *))completion {
	__weak typeof(self) weakSelf = self;
	[self sendFunction:[[TDGetStoryNotificationSettingsExceptions alloc] init]
		typedCompletion:^(TDChats *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			NSMutableArray *out = [NSMutableArray array];
			for (NSNumber *chatId in result.chatIds) {
				[out addObject:@{
					@"id" : chatId,
					@"title" : TGStorySenderName(weakSelf, chatId.longLongValue),
				}];
			}
			completion(out, nil);
		}];
}

- (void)setStoryReactionNotificationSource:(NSString *)source {
	[self setStoryReactionNotificationSource:source completion:nil];
}

- (void)setStoryReactionNotificationSource:(NSString *)source
								 completion:(void (^)(TDError *))completion {
	[self updateReactionNotificationSettings:^(TGReactionNotificationDraft *draft) {
		draft.storySource = [TGReactionNotificationDraft sourceKindForName:source];
	} completion:^(TDError *error) {
		if (completion)
			completion(error);
	}];
}

- (void)setStoryPreloading:(BOOL)preload onNetwork:(NSString *)type {
	[self setStoryPreloading:preload onNetwork:type completion:nil];
}

- (void)setStoryPreloading:(BOOL)preload
				  onNetwork:(NSString *)type
				 completion:(void (^)(TDError *error))completion {
	TDNetworkType *network = TGAutoDownloadNetworkTypeNamed(type);
	void (^send)(TDAutoDownloadSettings *) = ^(TDAutoDownloadSettings *base) {
		TGAutoDownloadDraft *draft = [TGAutoDownloadDraft draftFromSettings:base];
		draft.preloadStories = preload;
		[self setAutoDownloadSettings:[draft settings] forNetwork:network completion:completion];
	};
	TDAutoDownloadSettings *current = [self autoDownloadSettingsForNetwork:network];
	if (current) {
		send(current);
		return;
	}
	[self autoDownloadPresetNamed:@"low" completion:^(TDAutoDownloadSettings *settings, TDError *error) {
		if (error) {
			if (completion)
				completion(error);
			return;
		}
		send(settings);
	}];
}

#pragma mark - account switch

- (void)resetStoryPostCachesForAccountSwitch {
	[TGStoryPostWatcher cancelAllForAccountSwitch];
	[TGStoryComposer cancelAllForAccountSwitch];
}

@end
