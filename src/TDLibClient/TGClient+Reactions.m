#import "TGClient+ChatStore.h"
#import "TGNotificationCatalog.h"
#import "TGPreferences.h"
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
#import "TGReactionChips.h"
#import "TGAccountManager.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDLib.h"

static NSMutableDictionary *TGReactionIconPaths = nil;

static NSMutableDictionary *TGReactionCustomEmojiCache = nil;
static NSMutableDictionary *TGReactionCustomEmojiIconCache = nil;
static NSMutableDictionary *TGReactionCustomEmojiIconCallbacks = nil;
static NSMutableSet *TGReactionCustomEmojiPending = nil;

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
															   [TGReactionCustomEmojiResolved postObject:nil];
													   }];
}

static void TGReactionResolveCustomEmoji(NSString *key) {
	TGReactionResolveCustomEmojiIcon(key, nil);
}

static NSString *TGReactionDisplayEmoji(NSString *key) {
	NSString *known = TGReactionCustomEmojiCache[key];
	if (!known.length)
		TGReactionResolveCustomEmoji(key);
	return known;
}


static NSString *TGReactionEmojiForDisplay(TDReactionType *type) {
	return TGReactionEmojiOf(type, ^NSString *(NSString *key) {
		return TGReactionDisplayEmoji(key);
	});
}


@implementation TGClient (Reactions)
#pragma mark - sending

#pragma mark - reading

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

#pragma mark - unread reactions

#pragma mark - moderation

#pragma mark - chat settings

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
	if (!self.availableEffectReactionIds || !self.availableEffectStickerIds) {
		if (completion)
			completion(nil);
		return;
	}
	NSMutableArray *ids = [NSMutableArray array];
	[ids addObjectsFromArray:self.availableEffectReactionIds];
	[ids addObjectsFromArray:self.availableEffectStickerIds];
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


+ (NSString *)displayEmojiForType:(TDReactionType *)type {
	return TGReactionEmojiForDisplay(type);
}

+ (NSString *)knownEmojiForCustomEmojiId:(NSString *)customEmojiId {
	return customEmojiId.length ? TGReactionCustomEmojiCache[customEmojiId] : nil;
}

+ (NSArray *)reactionChipsFromTypedInfo:(TDMessageInteractionInfo *)info chatId:(int64_t)chatId {
	BOOL useSavedTagLabels = chatId != 0 && chatId == [[TGClient shared] savedMessagesChatId];
	return TGReactionChipsFromInfo(info, ^NSString *(NSString *key) {
		return TGReactionDisplayEmoji(key);
	}, ^NSString *(TDReactionType *type) {
		if (!useSavedTagLabels)
			return nil;
		NSString *plainEmoji = type.kind == TDReactionTypeKindReactionTypeEmoji
			? ((TDReactionTypeEmoji *)type).emoji
			: nil;
		int64_t customEmojiId = type.kind == TDReactionTypeKindReactionTypeCustomEmoji
			? ((TDReactionTypeCustomEmoji *)type).customEmojiId
			: 0;
		return [[TGClient shared] cachedSavedMessagesTagLabelForEmoji:plainEmoji customEmojiId:customEmojiId];
	});
}

@end
