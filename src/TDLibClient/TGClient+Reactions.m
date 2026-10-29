#import "TGClient+ChatStore.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+ChatState.h"
#import "TGClient+Private.h"
#import "TGClient+Reactions.h"
#import "TGClient+TypedAnswer.h"
#import "TGClient+TDSenders.h"
#import "TGClient+Files.h"
#import "TGClient+Premium.h"
#import "TGClient+SavedMessages.h"
#import "TGMessageModel.h"
#import "TGMessageTopic.h"
#import "TGReactionModels.h"
#import "TGAccountManager.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDLib.h"

static BOOL TGReactionsChatIsForum(TGClient *client, int64_t chatId) {
	return [client isForumChat:[client chatForId:chatId]];
}

static NSString *const TGReactionPlaceholder = @"\U00002B50";
static NSString *const TGQuickReactionDefaultsKey = @"TGQuickReactionEmoji";
static NSString *TGQuickReaction = nil;
static NSString *const TGReactionPaidGlyph = @"\U00002B50";
static NSString *const TGReactionEffectStarEmoji = @"✨";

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
		default:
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
		default:
			return @"";
	}
}

NSString *const TGReactionCustomEmojiResolvedNotification =
	@"TGReactionCustomEmojiResolvedNotification";

static NSMutableDictionary *TGReactionCustomEmojiCache = nil;
static NSMutableDictionary *TGReactionCustomEmojiIconCache = nil;
static NSMutableDictionary *TGReactionCustomEmojiIconCallbacks = nil;
static NSMutableSet *TGReactionCustomEmojiPending = nil;

static BOOL TGReactionIsCustom(TDReactionType *type) {
	return type.kind == TDReactionTypeKindReactionTypeCustomEmoji ||
		type.kind == TDReactionTypeKindReactionTypePaid;
}

static NSString *TGReactionCustomEmojiKey(TDReactionType *type) {
	if (type.kind != TDReactionTypeKindReactionTypeCustomEmoji)
		return nil;
	int64_t customEmojiId = ((TDReactionTypeCustomEmoji *)type).customEmojiId;
	return customEmojiId ? [NSString stringWithFormat:@"%lld", customEmojiId] : nil;
}

static void TGReactionResolveCustomEmojiIcon(NSString *key, void (^completion)(TDSticker *icon)) {
	if (!key.length) {
		if (completion)
			completion(nil);
		return;
	}
	TDSticker *known = TGReactionCustomEmojiIconCache[key];
	if (known) {
		if (completion)
			completion(known);
		return;
	}
	if (completion) {
		if (!TGReactionCustomEmojiIconCallbacks)
			TGReactionCustomEmojiIconCallbacks = [NSMutableDictionary dictionary];
		NSMutableArray *waiters = TGReactionCustomEmojiIconCallbacks[key];
		if (!waiters) {
			waiters = [NSMutableArray array];
			TGReactionCustomEmojiIconCallbacks[key] = waiters;
		}
		[waiters addObject:[completion copy]];
	}

	if (!TGReactionCustomEmojiPending)
		TGReactionCustomEmojiPending = [NSMutableSet set];
	if ([TGReactionCustomEmojiPending containsObject:key])
		return;
	[TGReactionCustomEmojiPending addObject:key];

	[[TGClient shared] tdGetCustomEmojiStickersWithCustomEmojiIds:@[ @([key longLongValue]) ]
													   completion:^(TDStickers *result, TDError *error) {
														   TDSticker *resolved = nil;
														   for (TDSticker *sticker in result.stickers) {
															   if (sticker.fullType.kind != TDStickerFullTypeKindStickerFullTypeCustomEmoji)
																   continue;
															   NSString *stickerKey = [NSString stringWithFormat:@"%lld",
																   ((TDStickerFullTypeCustomEmoji *)sticker.fullType).customEmojiId];
															   if ([stickerKey isEqualToString:key]) {
																   resolved = sticker;
																   break;
															   }
														   }
														   BOOL learned = NO;
														   if (resolved) {
															   if (resolved.emoji.length) {
																   if (!TGReactionCustomEmojiCache)
																	   TGReactionCustomEmojiCache = [NSMutableDictionary dictionary];
																   TGReactionCustomEmojiCache[key] = resolved.emoji;
																   learned = YES;
															   }
															   if (!TGReactionCustomEmojiIconCache)
																   TGReactionCustomEmojiIconCache = [NSMutableDictionary dictionary];
															   TGReactionCustomEmojiIconCache[key] = resolved;
														   }
														   [TGReactionCustomEmojiPending removeObject:key];
														   NSArray *waiters = TGReactionCustomEmojiIconCallbacks[key];
														   [TGReactionCustomEmojiIconCallbacks removeObjectForKey:key];
														   for (void (^waiter)(TDSticker *) in waiters)
															   waiter(resolved);
														   if (learned)
															   [[NSNotificationCenter defaultCenter]
																   postNotificationName:TGReactionCustomEmojiResolvedNotification
																				 object:nil];
													   }];
}

static void TGReactionResolveCustomEmoji(NSString *key) {
	TGReactionResolveCustomEmojiIcon(key, nil);
}

static NSString *TGReactionEmoji(TDReactionType *type) {
	switch (type.kind) {
		case TDReactionTypeKindReactionTypePaid:
			return TGReactionPaidGlyph;
		case TDReactionTypeKindReactionTypeEmoji: {
			NSString *emoji = ((TDReactionTypeEmoji *)type).emoji;
			return emoji.length ? emoji : TGReactionPlaceholder;
		}
		case TDReactionTypeKindReactionTypeCustomEmoji: {
			NSString *key = TGReactionCustomEmojiKey(type);
			NSString *known = key ? TGReactionCustomEmojiCache[key] : nil;
			if (known.length)
				return known;
			TGReactionResolveCustomEmoji(key);
			return TGReactionPlaceholder;
		}
		default:
			return TGReactionPlaceholder;
	}
}

static void TGAppendReactionEmoji(NSArray *list, NSMutableArray *out, NSMutableSet *premiumOut) {
	for (TDAvailableReaction *entry in list) {
		if (TGReactionIsCustom(entry.type))
			continue;
		NSString *emoji = TGReactionEmoji(entry.type);
		if (emoji.length && ![emoji isEqualToString:TGReactionPlaceholder]) {
			[out addObject:emoji];
			if (entry.needsPremium && premiumOut)
				[premiumOut addObject:emoji];
		}
	}
}

static NSMutableDictionary *TGReactionIconPaths = nil;

static NSMutableSet *TGReactionsInFlight = nil;
static NSTimeInterval TGReactionInFlightTimeout = 5.0;

static NSString *TGReactionInFlightKey(int64_t chatId, int64_t messageId, NSString *emoji) {
	return [NSString stringWithFormat:@"%lld:%lld:%@", chatId, messageId, emoji ?: @""];
}

static NSString *TGReactionSenderName(TGClient *client, int64_t senderId) {
	if (!client || senderId == 0)
		return @"";
	if (senderId > 0)
		return [client nameForUserId:senderId] ?: @"";
	return [client chatForId:senderId].title ?: @"";
}

static NSArray *TGReactionChipsFromInfo(TDMessageInteractionInfo *info, int64_t chatId) {
	TDMessageReactions *box = info.reactions;
	if (!box)
		return @[];

	BOOL useSavedTagLabels = chatId != 0 && chatId == [[TGClient shared] savedMessagesChatId];
	NSMutableArray *out = [NSMutableArray array];
	for (TDMessageReaction *r in box.reactions) {
		TDReactionType *type = r.type;
		NSString *label = nil;
		if (useSavedTagLabels) {
			NSString *plainEmoji = type.kind == TDReactionTypeKindReactionTypeEmoji
				? ((TDReactionTypeEmoji *)type).emoji
				: nil;
			int64_t customEmojiId = type.kind == TDReactionTypeKindReactionTypeCustomEmoji
				? ((TDReactionTypeCustomEmoji *)type).customEmojiId
				: 0;
			label = [[TGClient shared] cachedSavedMessagesTagLabelForEmoji:plainEmoji customEmojiId:customEmojiId];
		}
		[out addObject:[[TGReactionChip alloc] initWithEmoji:TGReactionEmoji(type)
													   count:r.totalCount
													  chosen:r.isChosen
													  custom:TGReactionIsCustom(type)
														paid:type.kind == TDReactionTypeKindReactionTypePaid
											   customEmojiId:TGReactionCustomEmojiKey(type) ?: @""
										canGetAddedReactions:box.canGetAddedReactions
													   label:label.length ? label : nil]];
	}
	return out;
}

@implementation TGClient (Reactions)

#pragma mark - sending

- (void)addReaction:(NSString *)emoji
		  toMessage:(int64_t)messageId
			 inChat:(int64_t)chatId
				big:(BOOL)big
		 completion:(void (^)(BOOL ok))completion {
	if (!emoji.length) {
		if (completion)
			completion(NO);
		return;
	}
	[self tdAddMessageReactionWithChatId:chatId
							   messageId:messageId
							reactionType:TGReactionTypeForEmoji(emoji)
								   isBig:big
				   updateRecentReactions:YES
							  completion:^(TDOk *result, TDError *error) {
								  if (completion)
									  completion(error == nil);
							  }];
}

- (void)removeReaction:(NSString *)emoji
		   fromMessage:(int64_t)messageId
				inChat:(int64_t)chatId
			completion:(void (^)(BOOL ok))completion {
	if (!emoji.length) {
		if (completion)
			completion(NO);
		return;
	}
	[self tdRemoveMessageReactionWithChatId:chatId
								  messageId:messageId
							   reactionType:TGReactionTypeForEmoji(emoji)
								 completion:^(TDOk *result, TDError *error) {
									 if (completion)
										 completion(error == nil);
								 }];
}

- (BOOL)isReactionInFlightForMessage:(int64_t)messageId
							  inChat:(int64_t)chatId
							   emoji:(NSString *)emoji {
	if (!TGReactionsInFlight)
		return NO;
	return [TGReactionsInFlight containsObject:TGReactionInFlightKey(chatId, messageId, emoji)];
}

- (void)toggleReaction:(NSString *)emoji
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

	__weak typeof(self) weakSelf = self;
	[self reactionChipsForMessage:messageId inChat:chatId
					   completion:^(NSArray *chips) {
						   TGClient *strongSelf = weakSelf;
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
							   [strongSelf removeReaction:emoji fromMessage:messageId inChat:chatId completion:afterToggle];
							   return;
						   }
						   NSInteger quota = TGReactionUserQuota([strongSelf isPremiumAccount]);
						   if (quota > 0 && otherChosen.count >= (NSUInteger)quota) {
							   NSString *toReplace = otherChosen.firstObject;
							   [strongSelf removeReaction:toReplace fromMessage:messageId inChat:chatId
											   completion:^(BOOL __unused removeOk) {
												   [strongSelf addReaction:emoji toMessage:messageId inChat:chatId big:big completion:afterToggle];
											   }];
							   return;
						   }
						   [strongSelf addReaction:emoji toMessage:messageId inChat:chatId big:big completion:afterToggle];
					   }];
}

- (NSString *)quickReactionEmoji {
	if (!TGQuickReaction.length) {
		NSString *stored = [[NSUserDefaults standardUserDefaults]
			stringForKey:[TGAccountManager defaultsKey:TGQuickReactionDefaultsKey]];
		if (stored.length)
			TGQuickReaction = [stored copy];
	}
	return TGQuickReaction.length ? TGQuickReaction : @"\U0001F44D";
}

- (void)setQuickReactionEmoji:(NSString *)emoji {
	[self setQuickReactionEmoji:emoji completion:nil];
}

- (void)setQuickReactionEmoji:(NSString *)emoji completion:(void (^)(BOOL ok))completion {
	if (!emoji.length) {
		if (completion)
			completion(NO);
		return;
	}
	NSString *previous = TGQuickReaction;
	TGQuickReaction = [emoji copy];
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	NSString *defaultsKey = [TGAccountManager defaultsKey:TGQuickReactionDefaultsKey];
	[defaults setObject:TGQuickReaction forKey:defaultsKey];
	[defaults synchronize];
	[self tdSetDefaultReactionTypeWithReactionType:TGReactionTypeForEmoji(emoji)
										completion:^(TDOk *result, TDError *error) {
											BOOL ok = error == nil;
											if (!ok) {
												TGQuickReaction = previous;
												[defaults setObject:TGQuickReaction forKey:defaultsKey];
												[defaults synchronize];
											}
											if (completion)
												completion(ok);
										}];
}

- (void)applyServerDefaultReactionType:(NSDictionary *)reactionType {
	NSString *emoji = TGReactionEmoji([TDReactionType objectWithJSON:reactionType]);
	if (!emoji.length || [emoji isEqualToString:TGReactionPlaceholder])
		return;
	if ([emoji isEqualToString:TGQuickReaction])
		return;
	TGQuickReaction = [emoji copy];
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	[defaults setObject:TGQuickReaction forKey:[TGAccountManager defaultsKey:TGQuickReactionDefaultsKey]];
	[defaults synchronize];
}

#pragma mark - reading

+ (NSArray *)reactionChipsFromInteractionInfo:(NSDictionary *)info chatId:(int64_t)chatId {
	return TGReactionChipsFromInfo([TDMessageInteractionInfo objectWithJSON:info], chatId);
}

+ (NSArray *)typedReactionChips:(id)chips {
	if (![chips isKindOfClass:NSArray.class])
		return @[];
	NSIndexSet *typed = [chips indexesOfObjectsPassingTest:^BOOL(id chip, NSUInteger __unused index, BOOL __unused *stop) {
		return [chip isKindOfClass:TGReactionChip.class];
	}];
	return typed.count == [chips count] ? chips : [chips objectsAtIndexes:typed];
}

+ (NSArray *)reactionChipsFromMessage:(NSDictionary *)message chatId:(int64_t)chatId {
	if (![message isKindOfClass:NSDictionary.class])
		return @[];

	id ready = message[@"reactionChips"];
	if ([ready isKindOfClass:NSArray.class])
		return [self typedReactionChips:ready];

	return TGReactionChipsFromInfo(TGMessageModel(message).interactionInfo, chatId);
}

+ (NSArray *)resolvedChips:(NSArray *)input {
	NSArray *chips = [self typedReactionChips:input];
	if (!chips.count)
		return chips;

	NSMutableArray *out = nil;
	for (NSInteger i = 0; i < chips.count; i++) {
		TGReactionChip *chip = chips[i];
		NSString *key = chip.customEmojiId;
		if (!key.length)
			continue;
		NSString *known = TGReactionCustomEmojiCache[key];
		if (!known.length || [known isEqualToString:chip.emoji])
			continue;
		if (!out)
			out = [chips mutableCopy];
		out[i] = [chip chipWithEmoji:known];
	}
	return out ?: chips;
}

+ (NSArray *)resolvedReactors:(NSArray *)reactors {
	if (![reactors isKindOfClass:NSArray.class] || !reactors.count)
		return reactors;

	NSMutableArray *out = nil;
	for (NSInteger i = 0; i < reactors.count; i++) {
		TGReactionReactor *reactor = reactors[i];
		if (![reactor isKindOfClass:TGReactionReactor.class])
			continue;
		NSString *key = reactor.customEmojiId;
		if (!key.length)
			continue;
		NSString *known = TGReactionCustomEmojiCache[key];
		if (!known.length || [known isEqualToString:reactor.emoji])
			continue;
		if (!out)
			out = [reactors mutableCopy];
		out[i] = [reactor reactorWithEmoji:known];
	}
	return out ?: reactors;
}

+ (NSString *)reactionSummaryFromChips:(NSArray *)chips {
	return [TGReactionChip summaryOfChips:chips];
}

+ (NSString *)emojiOfMessageEffect:(TDMessageEffect *)effect {
	if (effect.emoji.length)
		return effect.emoji;
	if (effect.type.kind != TDMessageEffectTypeKindMessageEffectTypePremiumSticker)
		return @"";
	NSString *stickerEmoji = ((TDMessageEffectTypePremiumSticker *)effect.type).sticker.emoji;
	return stickerEmoji.length ? stickerEmoji : TGReactionEffectStarEmoji;
}

- (void)reactionChipsForMessage:(int64_t)messageId
						 inChat:(int64_t)chatId
					 completion:(void (^)(NSArray *chips))completion {
	[self tdGetMessageWithChatId:chatId messageId:messageId completion:^(TDMessage *message, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(@[]);
			return;
		}
		completion(TGReactionChipsFromInfo(message.interactionInfo, chatId));
	}];
}

- (void)availableReactionsForMessage:(int64_t)messageId
							  inChat:(int64_t)chatId
						  completion:(void (^)(TGReactionAvailability *availability))completion {
	[self tdGetMessageAvailableReactionsWithChatId:chatId messageId:messageId rowSize:7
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

- (void)addedReactionsForMessage:(int64_t)messageId
						  inChat:(int64_t)chatId
						   emoji:(NSString *)emoji
						  offset:(NSString *)offset
						   limit:(NSInteger)limit
					  completion:(void (^)(NSArray *reactors,
									 NSString *nextOffset,
									 NSInteger totalCount))completion {
	TDReactionType *reactionType = emoji.length ? TGReactionTypeForEmoji(emoji) : nil;
	__weak typeof(self) weakSelf = self;
	[self tdGetMessageAddedReactionsWithChatId:chatId
									 messageId:messageId
								  reactionType:reactionType
										offset:offset ?: @""
										 limit:(int32_t)(limit > 0 ? limit : 50)
									completion:^(TDAddedReactions *result, TDError *error) {
										if (!completion)
											return;
										TGClient *strongSelf = weakSelf;
										if (!strongSelf || error) {
											completion(@[], @"", 0);
											return;
										}
										NSMutableArray *out = [NSMutableArray array];
										for (TDAddedReaction *r in result.reactions) {
											int64_t senderId = TGReactionSenderId(r.senderId);
											[out addObject:[[TGReactionReactor alloc]
															   initWithSenderId:senderId
																		   name:TGReactionSenderName(strongSelf, senderId)
																		  emoji:TGReactionEmoji(r.type)
																  customEmojiId:TGReactionCustomEmojiKey(r.type) ?: @""
																		   date:r.date
																		  stars:0
																			top:NO
																	  anonymous:NO]];
										}
										completion(out, result.nextOffset ?: @"", result.totalCount);
									}];
}

- (void)paidReactorsForMessage:(int64_t)messageId
						inChat:(int64_t)chatId
					completion:(void (^)(NSArray *reactors))completion {
	if (!completion)
		return;
	[self tdGetMessageWithChatId:chatId messageId:messageId completion:^(TDMessage *message, TDError *error) {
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

- (void)reactionUsageForMessage:(int64_t)messageId
						 inChat:(int64_t)chatId
					 completion:(void (^)(NSArray *chosenEmoji,
									NSArray *existingReactionTypes,
									NSInteger usedCount,
									NSInteger maxCount,
									BOOL canAddMore))completion {
	if (!completion)
		return;
	__weak typeof(self) weakSelf = self;
	[self reactionChipsForMessage:messageId inChat:chatId completion:^(NSArray *chips) {
		TGClient *strongSelf = weakSelf;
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
		[strongSelf availableReactionsInChat:chatId
								  completion:^(NSArray *emojis, BOOL allowsAll, NSInteger maxCount,
									  BOOL __unused hasAnyReactionsAllowed) {
									  NSInteger max = maxCount > 0 ? maxCount : 1;
									  NSInteger used = (NSInteger)chosen.count;
									  BOOL room = TGReactionHasRoomForMore(used, totalDistinctOnMessage, max, premium);
									  completion(chosen, existingTypes, used, max, room);
								  }];
	}];
}

- (void)reactionIconPathForEmoji:(NSString *)emoji
					  completion:(void (^)(NSString *path))completion {
	if (!completion)
		return;
	if (!emoji.length) {
		completion(nil);
		return;
	}
	if (!TGReactionIconPaths)
		TGReactionIconPaths = [[NSMutableDictionary alloc] init];
	NSString *cached = TGReactionIconPaths[emoji];
	if ([cached isKindOfClass:NSString.class] && cached.length) {
		completion(cached);
		return;
	}
	__weak typeof(self) weakSelf = self;
	[self tdGetEmojiReactionWithEmoji:emoji completion:^(TDEmojiReaction *info, TDError *error) {
		TGClient *strongSelf = weakSelf;
		TDFile *file = info.staticIcon.sticker;
		if (!strongSelf || !file) {
			completion(nil);
			return;
		}
		[strongSelf downloadFile:file.identifier completion:^(NSString *path) {
			if ([path isKindOfClass:NSString.class] && path.length)
				[TGReactionIconPaths setObject:path forKey:emoji];
			completion([path isKindOfClass:NSString.class] && path.length ? path : nil);
		}];
	}];
}

- (void)reactionIconPathForCustomEmojiId:(NSString *)customEmojiId
							  completion:(void (^)(NSString *path))completion {
	if (!completion)
		return;
	if (!customEmojiId.length) {
		completion(nil);
		return;
	}
	__weak typeof(self) weakSelf = self;
	TGReactionResolveCustomEmojiIcon(customEmojiId, ^(TDSticker *icon) {
		TGClient *strongSelf = weakSelf;
		TDFile *file = icon.thumbnail.file ?: icon.sticker;
		if (!strongSelf || !file) {
			completion(nil);
			return;
		}
		[strongSelf downloadFile:file.identifier completion:completion];
	});
}

#pragma mark - live chip updates

- (void)resetReactionCachesForAccountSwitch {
	TGQuickReaction = nil;
	[TGReactionsInFlight removeAllObjects];
}

#pragma mark - unread reactions

- (void)unreadReactionsInChat:(int64_t)chatId
				fromMessageId:(int64_t)fromMessageId
						limit:(NSInteger)limit
				   completion:(void (^)(NSArray *messageIds))completion {
	[self unreadReactionsInChat:chatId
					   threadId:0
			directMessagesTopic:0
					 savedTopic:0
				  fromMessageId:fromMessageId
						  limit:limit
					 completion:completion];
}

- (void)unreadReactionsInChat:(int64_t)chatId
					 threadId:(int64_t)threadId
		  directMessagesTopic:(int64_t)directMessagesTopicId
				   savedTopic:(int64_t)savedTopicId
				fromMessageId:(int64_t)fromMessageId
						limit:(NSInteger)limit
				   completion:(void (^)(NSArray *messageIds))completion {
	TDMessageTopic *topic = TGTopicMessageTopic(threadId, directMessagesTopicId, savedTopicId,
		TGReactionsChatIsForum(self, chatId));
	[self tdSearchChatMessagesWithChatId:chatId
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

- (void)markReactionsReadInChat:(int64_t)chatId {
	[self tdReadAllChatReactionsWithChatId:chatId completion:nil];
}

- (void)markReactionsReadInChat:(int64_t)chatId forumTopicId:(int64_t)topicId {
	if (topicId == 0) {
		[self markReactionsReadInChat:chatId];
		return;
	}
	[self tdReadAllForumTopicReactionsWithChatId:chatId forumTopicId:(int32_t)topicId completion:nil];
}

#pragma mark - moderation

- (void)reactionPermissionsForMessage:(int64_t)messageId
							   inChat:(int64_t)chatId
						   completion:(void (^)(BOOL canDelete,
										  BOOL canReport))completion {
	[self tdGetMessagePropertiesWithChatId:chatId messageId:messageId completion:^(TDMessageProperties *properties, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(NO, NO);
			return;
		}
		completion(properties.canDeleteReactions, properties.canReportReactions);
	}];
}

- (void)deleteReactionsFromSender:(int64_t)senderId
						onMessage:(int64_t)messageId
						   inChat:(int64_t)chatId {
	[self deleteReactionsFromSender:senderId onMessage:messageId inChat:chatId completion:nil];
}

- (void)deleteReactionsFromSender:(int64_t)senderId
						onMessage:(int64_t)messageId
						   inChat:(int64_t)chatId
					   completion:(void (^)(BOOL ok))completion {
	if (senderId == 0) {
		if (completion)
			completion(NO);
		return;
	}
	[self tdDeleteMessageReactionsFromSenderWithChatId:chatId
											 messageId:messageId
											  senderId:TGReactionSenderObject(senderId)
											completion:^(TDOk *result, TDError *error) {
												if (completion)
													completion(error == nil);
											}];
}

- (void)deleteAllRecentReactionsFromSender:(int64_t)senderId
									inChat:(int64_t)chatId {
	[self deleteAllRecentReactionsFromSender:senderId inChat:chatId completion:nil];
}

- (void)deleteAllRecentReactionsFromSender:(int64_t)senderId
									inChat:(int64_t)chatId
								completion:(void (^)(BOOL ok))completion {
	if (senderId == 0) {
		if (completion)
			completion(NO);
		return;
	}
	[self tdDeleteAllRecentMessageReactionsFromSenderWithChatId:chatId
													   senderId:TGReactionSenderObject(senderId)
													 completion:^(TDOk *result, TDError *error) {
														 if (completion)
															 completion(error == nil);
													 }];
}

- (void)reportReactionsFromSender:(int64_t)senderId
						onMessage:(int64_t)messageId
						   inChat:(int64_t)chatId {
	[self reportReactionsFromSender:senderId onMessage:messageId inChat:chatId completion:nil];
}

- (void)reportReactionsFromSender:(int64_t)senderId
						onMessage:(int64_t)messageId
						   inChat:(int64_t)chatId
					   completion:(void (^)(BOOL ok))completion {
	if (senderId == 0) {
		if (completion)
			completion(NO);
		return;
	}
	[self tdReportMessageReactionsWithChatId:chatId
								   messageId:messageId
									senderId:TGReactionSenderObject(senderId)
								  completion:^(TDOk *result, TDError *error) {
									  if (completion)
										  completion(error == nil);
								  }];
}

#pragma mark - chat settings

- (void)availableReactionsInChat:(int64_t)chatId
					  completion:(void (^)(NSArray *emojis,
									 BOOL allowsAll,
									 NSInteger maxCount,
									 BOOL hasAnyReactionsAllowed))completion {
	[self tdGetChatWithChatId:chatId completion:^(TDChat *chat, TDError *error) {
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
			NSString *emoji = TGReactionEmoji(type);
			if (emoji.length && ![emoji isEqualToString:TGReactionPlaceholder])
				[emojis addObject:emoji];
		}
		completion(emojis, NO, maxCount, some.reactions.count > 0);
	}];
}

#pragma mark - message effects

- (void)messageEffect:(int64_t)effectId completion:(void (^)(TDMessageEffect *effect))completion {
	if (!effectId) {
		if (completion)
			completion(nil);
		return;
	}
	if (!self.effectCache)
		self.effectCache = [NSMutableDictionary dictionary];
	TDMessageEffect *cached = self.effectCache[@(effectId)];
	if (cached) {
		if (completion)
			completion(cached);
		return;
	}
	__weak typeof(self) weakSelf = self;
	[self tdGetMessageEffectWithEffectId:effectId completion:^(TDMessageEffect *effect, TDError *error) {
		if (error) {
			if (completion)
				completion(nil);
			return;
		}
		typeof(self) strongSelf = weakSelf;
		if (strongSelf)
			strongSelf.effectCache[@(effectId)] = effect;
		if (completion)
			completion(effect);
	}];
}

- (void)availableMessageEffectsWithCompletion:(void (^)(NSArray *))completion {
	NSMutableArray *ids = [NSMutableArray array];
	[ids addObjectsFromArray:self.availableEffectReactionIds ?: @[]];
	[ids addObjectsFromArray:self.availableEffectStickerIds ?: @[]];
	if (!ids.count) {
		if (completion)
			completion(@[]);
		return;
	}
	NSMutableArray *results = [NSMutableArray arrayWithCapacity:ids.count];
	for (NSInteger i = 0; i < ids.count; i++)
		[results addObject:[NSNull null]];
	__block NSInteger remaining = (NSInteger)ids.count;
	for (NSInteger i = 0; i < ids.count; i++) {
		NSNumber *effectId = ids[i];
		NSInteger index = i;
		[self messageEffect:[effectId longLongValue] completion:^(TDMessageEffect *effect) {
			if (effect)
				results[index] = effect;
			remaining--;
			if (remaining <= 0 && completion) {
				NSMutableArray *cleaned = [NSMutableArray arrayWithCapacity:results.count];
				for (id item in results)
					if ([item isKindOfClass:TDMessageEffect.class])
						[cleaned addObject:item];
				completion(cleaned);
			}
		}];
	}
}

@end
