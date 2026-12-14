#import "TGReactionChips.h"
#import "TGReactionModels.h"
#import "TDLib.h"

NSString *const TGReactionPlaceholder = @"\U00002B50";
static NSString *const TGReactionPaidGlyph = @"\U00002B50";
static NSString *const TGReactionEffectStarEmoji = @"✨";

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

NSString *TGReactionEmojiOf(TDReactionType *type, TGReactionEmojiLookup lookup) {
	switch (type.kind) {
		case TDReactionTypeKindReactionTypePaid:
			return TGReactionPaidGlyph;
		case TDReactionTypeKindReactionTypeEmoji: {
			NSString *emoji = ((TDReactionTypeEmoji *)type).emoji;
			return emoji.length ? emoji : TGReactionPlaceholder;
		}
		case TDReactionTypeKindReactionTypeCustomEmoji: {
			NSString *key = TGReactionCustomEmojiKey(type);
			NSString *known = key && lookup ? lookup(key) : nil;
			return known.length ? known : TGReactionPlaceholder;
		}
		case TDReactionTypeKindReactionTypeUnknown:
			return TGReactionPlaceholder;
	}
}

NSArray *TGReactionChipsFromInfo(TDMessageInteractionInfo *info, TGReactionEmojiLookup emojiLookup, NSString *_Nullable (^savedTagLabel)(TDReactionType *type)) {
	TDMessageReactions *box = info.reactions;
	if (!box)
		return @[];

	NSMutableArray *out = [NSMutableArray array];
	for (TDMessageReaction *r in box.reactions) {
		TDReactionType *type = r.type;
		NSString *label = savedTagLabel ? savedTagLabel(type) : nil;
		[out addObject:[[TGReactionChip alloc] initWithEmoji:TGReactionEmojiOf(type, emojiLookup)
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

NSArray *TGReactionResolvedChips(NSArray *input, TGReactionEmojiLookup lookup) {
	NSArray *chips = TGReactionTypedElements(input, TGReactionChip.class);
	if (!chips.count)
		return chips;

	NSMutableArray *out = nil;
	for (NSInteger i = 0; i < chips.count; i++) {
		TGReactionChip *chip = chips[i];
		NSString *key = chip.customEmojiId;
		if (!key.length)
			continue;
		NSString *known = lookup(key);
		if (!known.length || [known isEqualToString:chip.emoji])
			continue;
		if (!out)
			out = [chips mutableCopy];
		out[i] = [chip chipWithEmoji:known];
	}
	return out ?: chips;
}

NSArray *TGReactionResolvedReactors(NSArray *reactors, TGReactionEmojiLookup lookup) {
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
		NSString *known = lookup(key);
		if (!known.length || [known isEqualToString:reactor.emoji])
			continue;
		if (!out)
			out = [reactors mutableCopy];
		out[i] = [reactor reactorWithEmoji:known];
	}
	return out ?: reactors;
}

NSString *TGReactionEmojiOfMessageEffect(TDMessageEffect *effect) {
	if (effect.emoji.length)
		return effect.emoji;
	if (effect.type.kind != TDMessageEffectTypeKindMessageEffectTypePremiumSticker)
		return @"";
	NSString *stickerEmoji = ((TDMessageEffectTypePremiumSticker *)effect.type).sticker.emoji;
	return stickerEmoji.length ? stickerEmoji : TGReactionEffectStarEmoji;
}
