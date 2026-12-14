#import "TGClient+ChatManagement.h"
#import "TGNotificationCatalog.h"
#import "TGClient.h"
#import "TGReactionService.h"
#import "TGClient+Reactions.h"
#import "TGClient+SavedMessages.h"
#import "TGReactionModels.h"
#import "TDLib.h"
#import "TGClient+TDSenders.h"

NSString *const TGReactionPlaceholder = @"\U00002B50";
static NSString *const TGReactionPaidGlyph = @"\U00002B50";
static NSString *const TGReactionEffectStarEmoji = @"✨";
static NSMutableDictionary *TGReactionCustomEmojiCache = nil;
static NSMutableDictionary *TGReactionCustomEmojiIconCache = nil;
static NSMutableDictionary *TGReactionCustomEmojiIconCallbacks = nil;
static NSMutableSet *TGReactionCustomEmojiPending = nil;

BOOL TGReactionIsCustom(TDReactionType *type) {
	return type.kind == TDReactionTypeKindReactionTypeCustomEmoji ||
		type.kind == TDReactionTypeKindReactionTypePaid;
}


NSString *TGReactionCustomEmojiKey(TDReactionType *type) {
	if (type.kind != TDReactionTypeKindReactionTypeCustomEmoji)
		return nil;
	int64_t customEmojiId = ((TDReactionTypeCustomEmoji *)type).customEmojiId;
	return customEmojiId ? [NSString stringWithFormat:@"%lld", customEmojiId] : nil;
}


void TGReactionResolveCustomEmojiIcon(NSString *key, void (^completion)(TDSticker *icon)) {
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


NSString *TGReactionEmoji(TDReactionType *type) {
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
		case TDReactionTypeKindUnknown:
			return TGReactionPlaceholder;
	}
}


NSArray *TGReactionChipsFromInfo(TDMessageInteractionInfo *info, int64_t chatId) {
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

@implementation TGReactionService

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

+ (NSArray *)reactionChipsFromTypedInfo:(TDMessageInteractionInfo *)info chatId:(int64_t)chatId {
	return TGReactionChipsFromInfo(info, chatId);
}


+ (NSArray *)resolvedChips:(NSArray *)input {
	NSArray *chips = TGReactionTypedElements(input, TGReactionChip.class);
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

@end
