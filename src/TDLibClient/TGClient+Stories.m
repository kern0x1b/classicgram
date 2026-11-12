#import "TGClient+ChatState.h"
#import "TGNotificationCatalog.h"
#import "TGClient+Private.h"
#import "TGClient+TypedAnswer.h"
#import "TGClient+Notifications.h"
#import "TGReactionNotificationDraft.h"
#import "TGClient+Stories.h"
#import "TGClient+Contacts.h"
#import "TGClient+Storage.h"
#import "TGClient+TDSenders.h"
#import "TGAutoDownloadDraft.h"
#import "TGAutoDownloadSettings.h"
#import "TDLib.h"
#import "TGAccountManager.h"
#import "TGStoryDerivation.h"
#import "TGStoryService.h"
#import "TGStoryComposer.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDObject.h"

static const int32_t TGStoriesFailureCode = 500;

static TDError *TGStoriesFailure(NSString *message) {
	return [[TDError alloc] initWithCode:TGStoriesFailureCode message:message];
}

static NSArray *TGStoryArray(id value) {
	return [value isKindOfClass:NSArray.class] ? value : @[];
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
	NSString *title = [client chatForId:senderId].title;
	if (title.length)
		return title;
	return @"";
}

NSString *const TGStoryUpdateNotification = @"TGStoryUpdateNotification";

@interface TGClient (StoriesInternal)
- (NSArray *)flattenedStoryInteractions:(NSArray<TDStoryInteraction *> *)interactions;
- (void)handleFoundStories:(TDFoundStories *)result
					 error:(TDError *)error
				completion:(void (^)(NSArray *stories, NSString *nextOffset, NSInteger total, TDError *error))completion;
- (void)storyOptionInteger:(NSString *)name
				completion:(void (^)(NSInteger value, TDError *error))completion;
@end

@implementation TGClient (Stories)

#pragma mark - active stories

- (void)loadActiveStoriesArchived:(BOOL)archived
							completion:(void (^_Nullable)(TDError *_Nullable error))completion {
	[self sendFunction:[[TDLoadActiveStories alloc] initWithStoryList:TGStoryListFor(archived)]
		typedCompletion:^(__unused TDOk *result, TDError *error) {
			if (completion)
				completion(error);
		}];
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

- (void)markStoryRead:(NSInteger)storyId inChat:(int64_t)chatId {
	[self tdOpenStoryWithStoryPosterChatId:chatId storyId:(int32_t)storyId completion:nil];
	[self tdCloseStoryWithStoryPosterChatId:chatId storyId:(int32_t)storyId completion:nil];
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
			? ((TDStoryInteractionTypeView *)one.type).chosenReactionType
			: nil;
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

#pragma mark - stealth mode and statistics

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

#pragma mark - reporting and notifications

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
	[TGStoryService cancelStoryPostsForAccountSwitch];
	[TGStoryComposer cancelAllForAccountSwitch];
}

@end
