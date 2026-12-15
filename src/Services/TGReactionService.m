#import "TGReactionService.h"
#import "TGClient.h"
#import "TGClient+Reactions.h"
#import "TGClient+SavedMessages.h"
#import "TGNotificationCatalog.h"
#import "TGReactionModels.h"
#import "TGPreferences.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDLib.h"
#import "TGClient+TDSenders.h"
#import "TGClient+ChatStore.h"
#import "TGClient+ChatState.h"
#import "TGClient+Premium.h"
#import "TGClient+Files.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+TypedAnswer.h"
#import "TGMessageTopic.h"

static BOOL TGReactionsChatIsForum(TGClient *client, int64_t chatId) {
	return [client isForumChat:[client chatForId:chatId]];
}

static NSString *TGQuickReaction = nil;

static TDReactionType *TGReactionTypeForEmoji(NSString *emoji) {
	return [[TDReactionTypeEmoji alloc] initWithEmoji:emoji ?: @""];
}

static TDMessageSender *TGReactionSenderObject(int64_t senderId) {
	if (senderId < 0)
		return [[TDMessageSenderChat alloc] initWithChatId:senderId];
	return [[TDMessageSenderUser alloc] initWithUserId:senderId];
}

static int64_t TGReactionSenderId(TDMessageSender *sender) {
	switch (sender.kind) {
		case TDMessageSenderKindMessageSenderChat:
			return ((TDMessageSenderChat *)sender).chatId;
		case TDMessageSenderKindMessageSenderUser:
			return ((TDMessageSenderUser *)sender).userId;
		case TDMessageSenderKindUnknown:
			return 0;
	}
}

static NSInteger TGReactionUserQuota(BOOL isPremium) {
	return isPremium ? 3 : 1;
}

static BOOL TGReactionHasRoomForMore(NSInteger chosenByCurrentUser,
	NSInteger totalDistinctOnMessage,
	NSInteger chatMaxReactionCount,
	BOOL isPremium) {
	if (chosenByCurrentUser >= TGReactionUserQuota(isPremium))
		return NO;
	NSInteger effectiveChatMax = chatMaxReactionCount > 0 ? chatMaxReactionCount : 1;
	return totalDistinctOnMessage < effectiveChatMax;
}

static NSString *TGReactionUnavailability(TDReactionUnavailabilityReason *reason) {
	switch (reason.kind) {
		case TDReactionUnavailabilityReasonKindReactionUnavailabilityReasonAnonymousAdministrator:
		case TDReactionUnavailabilityReasonKindReactionUnavailabilityReasonGuest:
		case TDReactionUnavailabilityReasonKindReactionUnavailabilityReasonRestricted:
			return TGStr_Chat_SendReactionRestricted();
		case TDReactionUnavailabilityReasonKindUnknown:
			return @"";
	}
}

NSString *const TGReactionCustomEmojiResolvedNotification =
	@"TGReactionCustomEmojiResolvedNotification";


static void TGAppendReactionEmoji(NSArray *list, NSMutableArray *out, NSMutableSet *premiumOut) {
	for (TDAvailableReaction *entry in list) {
		if (TGReactionIsCustom(entry.type))
			continue;
		NSString *emoji = [TGClient displayEmojiForType:entry.type];
		if (emoji.length && ![emoji isEqualToString:TGReactionPlaceholder]) {
			[out addObject:emoji];
			if (entry.needsPremium && premiumOut)
				[premiumOut addObject:emoji];
		}
	}
}

static NSMutableSet *TGReactionsInFlight = nil;
static NSTimeInterval TGReactionInFlightTimeout = 5.0;

static NSString *TGReactionInFlightKey(int64_t chatId, int64_t messageId, NSString *emoji) {
	return [NSString stringWithFormat:@"%lld:%lld:%@", chatId, messageId, emoji ?: @""];
}

static NSString *TGReactionSenderName(TGClient *client, int64_t senderId) {
	if (!client || senderId == 0)
		return @"";
	if (senderId > 0)
		return [client nameForUserId:senderId] ?: TGStr_Contacts_UnknownName();
	return [client chatForId:senderId].title ?: TGStr_Contacts_UnknownName();
}

@implementation TGReactionService

+ (TGReactionEmojiLookup)customEmojiLookup {
	return ^NSString *(NSString *customEmojiId) {
		return [TGClient knownEmojiForCustomEmojiId:customEmojiId];
	};
}

+ (NSString *)savedMessagesTagLabelForEmoji:(NSString *)emoji inChat:(int64_t)chatId {
	if (!chatId || chatId != [[TGClient shared] savedMessagesChatId])
		return nil;
	return [[TGClient shared] cachedSavedMessagesTagLabelForEmoji:emoji customEmojiId:0];
}

+ (id)addCustomEmojiResolvedObserver:(void (^)(void))handler {
	return [TGReactionCustomEmojiResolved observe:^{
		if (handler)
			handler();
	}];
}

static id TGReactionCachesResetObserver = nil;
static id TGServerDefaultReactionTypeObserver = nil;

+ (void)initialize {
	if (self != TGReactionService.class)
		return;
	TGReactionCachesResetObserver = [TGReactionCachesReset observe:^{
		TGQuickReaction = nil;
		[TGReactionsInFlight removeAllObjects];
	}];
	TGServerDefaultReactionTypeObserver = [TGServerDefaultReactionTypeDidChange observe:^(TGServerDefaultReactionTypeDidChangePayload *payload) {
		[TGReactionService applyServerDefaultReactionType:payload.reactionType];
	}];
}

+ (void)addReaction:(NSString *)emoji
		  toMessage:(int64_t)messageId
			 inChat:(int64_t)chatId
				big:(BOOL)big
		 completion:(void (^)(BOOL ok))completion {
	if (!emoji.length) {
		if (completion)
			completion(NO);
		return;
	}
	[[TGClient shared] tdAddMessageReactionWithChatId:chatId
							   messageId:messageId
							reactionType:TGReactionTypeForEmoji(emoji)
								   isBig:big
				   updateRecentReactions:YES
							  completion:^(TDOk *result, TDError *error) {
								  if (completion)
									  completion(error == nil);
							  }];
}

+ (void)removeReaction:(NSString *)emoji
		   fromMessage:(int64_t)messageId
				inChat:(int64_t)chatId
			completion:(void (^)(BOOL ok))completion {
	if (!emoji.length) {
		if (completion)
			completion(NO);
		return;
	}
	[[TGClient shared] tdRemoveMessageReactionWithChatId:chatId
								  messageId:messageId
							   reactionType:TGReactionTypeForEmoji(emoji)
								 completion:^(TDOk *result, TDError *error) {
									 if (completion)
										 completion(error == nil);
								 }];
}

+ (BOOL)isReactionInFlightForMessage:(int64_t)messageId
							  inChat:(int64_t)chatId
							   emoji:(NSString *)emoji {
	if (!TGReactionsInFlight)
		return NO;
	return [TGReactionsInFlight containsObject:TGReactionInFlightKey(chatId, messageId, emoji)];
}

+ (void)toggleReaction:(NSString *)emoji
			 onMessage:(int64_t)messageId
				inChat:(int64_t)chatId
				   big:(BOOL)big
			completion:(void (^)(BOOL nowChosen, BOOL succeeded))completion {
	if (!emoji.length) {
		if (completion)
			completion(NO, NO);
		return;
	}

	if (!TGReactionsInFlight)
		TGReactionsInFlight = [NSMutableSet set];
	NSString *inFlightKey = TGReactionInFlightKey(chatId, messageId, emoji);
	[TGReactionsInFlight addObject:inFlightKey];
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(TGReactionInFlightTimeout * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{
			[TGReactionsInFlight removeObject:inFlightKey];
		});

	[TGReactionService reactionChipsForMessage:messageId inChat:chatId
					   completion:^(NSArray *chips) {
						   TGClient *strongSelf = [TGClient shared];
						   if (!strongSelf) {
							   [TGReactionsInFlight removeObject:inFlightKey];
							   if (completion)
								   completion(NO, NO);
							   return;
						   }
						   BOOL chosen = NO;
						   NSMutableArray *otherChosen = [NSMutableArray array];
						   for (TGReactionChip *chip in chips) {
							   if (!chip.chosen)
								   continue;
							   NSString *chipEmoji = chip.emoji;
							   if (!chipEmoji.length)
								   continue;
							   if ([chipEmoji isEqualToString:emoji])
								   chosen = YES;
							   else
								   [otherChosen addObject:chipEmoji];
						   }
						   void (^afterToggle)(BOOL) = ^(BOOL ok) {
							   [TGReactionsInFlight removeObject:inFlightKey];
							   if (completion)
								   completion(ok ? !chosen : chosen, ok);
						   };
						   if (chosen) {
							   [TGReactionService removeReaction:emoji fromMessage:messageId inChat:chatId completion:afterToggle];
							   return;
						   }
						   NSInteger quota = TGReactionUserQuota([strongSelf isPremiumAccount]);
						   if (quota > 0 && otherChosen.count >= (NSUInteger)quota) {
							   NSString *toReplace = otherChosen.firstObject;
							   [TGReactionService removeReaction:toReplace fromMessage:messageId inChat:chatId
											   completion:^(BOOL __unused removeOk) {
												   [TGReactionService addReaction:emoji toMessage:messageId inChat:chatId big:big completion:afterToggle];
											   }];
							   return;
						   }
						   [TGReactionService addReaction:emoji toMessage:messageId inChat:chatId big:big completion:afterToggle];
					   }];
}

+ (NSString *)quickReactionEmoji {
	if (!TGQuickReaction.length) {
		NSString *stored = [TGPreferences quickReactionEmoji];
		if (stored.length)
			TGQuickReaction = [stored copy];
	}
	return TGQuickReaction.length ? TGQuickReaction : @"\U0001F44D";
}

+ (void)setQuickReactionEmoji:(NSString *)emoji {
	[TGReactionService setQuickReactionEmoji:emoji completion:nil];
}

+ (void)applyServerDefaultReactionType:(TDReactionType *)reactionType {
	NSString *emoji = [TGClient displayEmojiForType:reactionType];
	if (!emoji.length || [emoji isEqualToString:TGReactionPlaceholder])
		return;
	if ([emoji isEqualToString:TGQuickReaction])
		return;
	TGQuickReaction = [emoji copy];
	[TGPreferences setQuickReactionEmoji:TGQuickReaction];
}

+ (void)setQuickReactionEmoji:(NSString *)emoji completion:(void (^)(BOOL ok))completion {
	if (!emoji.length) {
		if (completion)
			completion(NO);
		return;
	}
	NSString *previous = TGQuickReaction;
	TGQuickReaction = [emoji copy];
	[TGPreferences setQuickReactionEmoji:TGQuickReaction];
	[[TGClient shared] tdSetDefaultReactionTypeWithReactionType:TGReactionTypeForEmoji(emoji)
										completion:^(TDOk *result, TDError *error) {
											BOOL ok = error == nil;
											if (!ok) {
												TGQuickReaction = previous;
												[TGPreferences setQuickReactionEmoji:TGQuickReaction];
											}
											if (completion)
												completion(ok);
										}];
}

+ (void)reactionChipsForMessage:(int64_t)messageId
						 inChat:(int64_t)chatId
					 completion:(void (^)(NSArray *chips))completion {
	[[TGClient shared] tdGetMessageWithChatId:chatId messageId:messageId completion:^(TDMessage *message, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(@[]);
			return;
		}
		completion([TGClient reactionChipsFromTypedInfo:message.interactionInfo chatId:chatId]);
	}];
}

+ (void)availableReactionsForMessage:(int64_t)messageId
							  inChat:(int64_t)chatId
						  completion:(void (^)(TGReactionAvailability *availability))completion {
	[[TGClient shared] tdGetMessageAvailableReactionsWithChatId:chatId messageId:messageId rowSize:7
										completion:^(TDAvailableReactions *result, TDError *error) {
											if (!completion)
												return;
											if (error) {
												completion(nil);
												return;
											}
											NSMutableArray *emoji = [NSMutableArray array];
											NSMutableSet *needsPremium = [NSMutableSet set];
											NSArray *lists = @[ result.topReactions, result.recentReactions, result.popularReactions ];
											for (NSArray *list in lists) {
												NSMutableArray *listEmoji = [NSMutableArray array];
												TGAppendReactionEmoji(list, listEmoji, needsPremium);
												for (NSString *one in listEmoji) {
													if (![emoji containsObject:one])
														[emoji addObject:one];
												}
											}
											completion([[TGReactionAvailability alloc] initWithEmoji:emoji
																				   needsPremiumEmoji:needsPremium
																							  reason:TGReactionUnavailability(result.unavailabilityReason)]);
										}];
}

+ (void)addedReactionsForMessage:(int64_t)messageId
						  inChat:(int64_t)chatId
						   emoji:(NSString *)emoji
						  offset:(NSString *)offset
						   limit:(NSInteger)limit
					  completion:(void (^)(NSArray *reactors,
									 NSString *nextOffset,
									 NSInteger totalCount,
									 TDError *error))completion {
	TDReactionType *reactionType = emoji.length ? TGReactionTypeForEmoji(emoji) : nil;
	[[TGClient shared] tdGetMessageAddedReactionsWithChatId:chatId
									 messageId:messageId
								  reactionType:reactionType
										offset:offset ?: @""
										 limit:(int32_t)(limit > 0 ? limit : 50)
									completion:^(TDAddedReactions *result, TDError *error) {
										if (!completion)
											return;
										TGClient *strongSelf = [TGClient shared];
										if (!strongSelf || error) {
											completion(@[], nil, 0, error);
											return;
										}
										NSMutableArray *out = [NSMutableArray array];
										for (TDAddedReaction *r in result.reactions) {
											int64_t senderId = TGReactionSenderId(r.senderId);
											[out addObject:[[TGReactionReactor alloc]
															   initWithSenderId:senderId
																		   name:TGReactionSenderName(strongSelf, senderId)
																		  emoji:[TGClient displayEmojiForType:r.type]
																  customEmojiId:TGReactionCustomEmojiKey(r.type) ?: @""
																		   date:r.date
																		  stars:0
																			top:NO
																	  anonymous:NO]];
										}
										completion(out, result.nextOffset, result.totalCount, nil);
									}];
}

+ (void)paidReactorsForMessage:(int64_t)messageId
						inChat:(int64_t)chatId
					completion:(void (^)(NSArray *reactors))completion {
	if (!completion)
		return;
	[[TGClient shared] tdGetMessageWithChatId:chatId messageId:messageId completion:^(TDMessage *message, TDError *error) {
		if (error) {
			completion(@[]);
			return;
		}
		NSMutableArray *out = [NSMutableArray array];
		for (TDPaidReactor *r in message.interactionInfo.reactions.paidReactors) {
			int64_t senderId = TGReactionSenderId(r.senderId);
			BOOL anonymous = r.isAnonymous;
			[out addObject:[[TGReactionReactor alloc]
							   initWithSenderId:anonymous ? 0 : senderId
										   name:anonymous ? @"Anonymous" : TGReactionSenderName([TGClient shared], senderId)
										  emoji:@""
								  customEmojiId:@""
										   date:0
										  stars:r.starCount
											top:r.isTop
									  anonymous:anonymous]];
		}
		completion(out);
	}];
}

+ (void)reactionUsageForMessage:(int64_t)messageId
						 inChat:(int64_t)chatId
					 completion:(void (^)(NSArray *chosenEmoji,
									NSArray *existingReactionTypes,
									NSInteger usedCount,
									NSInteger maxCount,
									BOOL canAddMore))completion {
	if (!completion)
		return;
	[TGReactionService reactionChipsForMessage:messageId inChat:chatId completion:^(NSArray *chips) {
		TGClient *strongSelf = [TGClient shared];
		if (!strongSelf) {
			completion(@[], @[], 0, 1, YES);
			return;
		}
		NSMutableArray *chosen = [NSMutableArray array];
		NSMutableArray *existingTypes = [NSMutableArray array];
		for (TGReactionChip *chip in chips) {
			if (!chip.emoji.length)
				continue;
			[existingTypes addObject:chip.emoji];
			if (chip.chosen)
				[chosen addObject:chip.emoji];
		}
		NSInteger totalDistinctOnMessage = (NSInteger)chips.count;
		BOOL premium = [strongSelf isPremiumAccount];
		[TGReactionService availableReactionsInChat:chatId
								  completion:^(NSArray *emojis, BOOL allowsAll, NSInteger maxCount,
									  BOOL __unused hasAnyReactionsAllowed) {
									  NSInteger max = maxCount > 0 ? maxCount : 1;
									  NSInteger used = (NSInteger)chosen.count;
									  BOOL room = TGReactionHasRoomForMore(used, totalDistinctOnMessage, max, premium);
									  completion(chosen, existingTypes, used, max, room);
								  }];
	}];
}

+ (void)unreadReactionsInChat:(int64_t)chatId
				fromMessageId:(int64_t)fromMessageId
						limit:(NSInteger)limit
				   completion:(void (^)(NSArray *messageIds))completion {
	[TGReactionService unreadReactionsInChat:chatId
					   threadId:0
			directMessagesTopic:0
					 savedTopic:0
				  fromMessageId:fromMessageId
						  limit:limit
					 completion:completion];
}

+ (void)unreadReactionsInChat:(int64_t)chatId
					 threadId:(int64_t)threadId
		  directMessagesTopic:(int64_t)directMessagesTopicId
				   savedTopic:(int64_t)savedTopicId
				fromMessageId:(int64_t)fromMessageId
						limit:(NSInteger)limit
				   completion:(void (^)(NSArray *messageIds))completion {
	TDMessageTopic *topic = TGTopicMessageTopic(threadId, directMessagesTopicId, savedTopicId,
		TGReactionsChatIsForum([TGClient shared], chatId));
	[[TGClient shared] tdSearchChatMessagesWithChatId:chatId
								 topicId:topic
								   query:@""
								senderId:nil
						   fromMessageId:fromMessageId
								  offset:0
								   limit:(int32_t)(limit > 0 ? limit : 50)
								  filter:[[TDSearchMessagesFilterUnreadReaction alloc] init]
							  completion:^(TDFoundChatMessages *result, TDError *error) {
								  if (!completion)
									  return;
								  if (error) {
									  completion(@[]);
									  return;
								  }
								  NSMutableArray *ids = [NSMutableArray array];
								  for (TDMessage *m in result.messages)
									  [ids addObject:@(m.identifier)];
								  completion([[ids reverseObjectEnumerator] allObjects]);
							  }];
}

+ (void)reactionPermissionsForMessage:(int64_t)messageId
							   inChat:(int64_t)chatId
						   completion:(void (^)(BOOL canDelete,
										  BOOL canReport))completion {
	[[TGClient shared] tdGetMessagePropertiesWithChatId:chatId messageId:messageId completion:^(TDMessageProperties *properties, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(NO, NO);
			return;
		}
		completion(properties.canDeleteReactions, properties.canReportReactions);
	}];
}

+ (void)deleteReactionsFromSender:(int64_t)senderId
						onMessage:(int64_t)messageId
						   inChat:(int64_t)chatId {
	[TGReactionService deleteReactionsFromSender:senderId onMessage:messageId inChat:chatId completion:nil];
}

+ (void)deleteReactionsFromSender:(int64_t)senderId
						onMessage:(int64_t)messageId
						   inChat:(int64_t)chatId
					   completion:(void (^)(BOOL ok))completion {
	if (senderId == 0) {
		if (completion)
			completion(NO);
		return;
	}
	[[TGClient shared] tdDeleteMessageReactionsFromSenderWithChatId:chatId
											 messageId:messageId
											  senderId:TGReactionSenderObject(senderId)
											completion:^(TDOk *result, TDError *error) {
												if (completion)
													completion(error == nil);
											}];
}

+ (void)deleteAllRecentReactionsFromSender:(int64_t)senderId
									inChat:(int64_t)chatId {
	[TGReactionService deleteAllRecentReactionsFromSender:senderId inChat:chatId completion:nil];
}

+ (void)deleteAllRecentReactionsFromSender:(int64_t)senderId
									inChat:(int64_t)chatId
								completion:(void (^)(BOOL ok))completion {
	if (senderId == 0) {
		if (completion)
			completion(NO);
		return;
	}
	[[TGClient shared] tdDeleteAllRecentMessageReactionsFromSenderWithChatId:chatId
													   senderId:TGReactionSenderObject(senderId)
													 completion:^(TDOk *result, TDError *error) {
														 if (completion)
															 completion(error == nil);
													 }];
}

+ (void)reportReactionsFromSender:(int64_t)senderId
						onMessage:(int64_t)messageId
						   inChat:(int64_t)chatId {
	[TGReactionService reportReactionsFromSender:senderId onMessage:messageId inChat:chatId completion:nil];
}

+ (void)reportReactionsFromSender:(int64_t)senderId
						onMessage:(int64_t)messageId
						   inChat:(int64_t)chatId
					   completion:(void (^)(BOOL ok))completion {
	if (senderId == 0) {
		if (completion)
			completion(NO);
		return;
	}
	[[TGClient shared] tdReportMessageReactionsWithChatId:chatId
								   messageId:messageId
									senderId:TGReactionSenderObject(senderId)
								  completion:^(TDOk *result, TDError *error) {
									  if (completion)
										  completion(error == nil);
								  }];
}

+ (void)availableReactionsInChat:(int64_t)chatId
					  completion:(void (^)(NSArray *emojis,
									 BOOL allowsAll,
									 NSInteger maxCount,
									 BOOL hasAnyReactionsAllowed))completion {
	[[TGClient shared] tdGetChatWithChatId:chatId completion:^(TDChat *chat, TDError *error) {
		if (!completion)
			return;
		TDChatAvailableReactions *available = chat.availableReactions;
		if (error || !available) {
			completion(@[], NO, 1, NO);
			return;
		}
		if (available.kind == TDChatAvailableReactionsKindChatAvailableReactionsAll) {
			NSInteger maxCount = MAX(1, ((TDChatAvailableReactionsAll *)available).maxReactionCount);
			completion(@[], YES, maxCount, YES);
			return;
		}
		TDChatAvailableReactionsSome *some = (TDChatAvailableReactionsSome *)available;
		NSInteger maxCount = MAX(1, some.maxReactionCount);
		NSMutableArray *emojis = [NSMutableArray array];
		for (TDReactionType *type in some.reactions) {
			if (TGReactionIsCustom(type))
				continue;
			NSString *emoji = [TGClient displayEmojiForType:type];
			if (emoji.length && ![emoji isEqualToString:TGReactionPlaceholder])
				[emojis addObject:emoji];
		}
		completion(emojis, NO, maxCount, some.reactions.count > 0);
	}];
}

@end
