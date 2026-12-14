#import "TGRichText.h"
#import "TDLib.h"

NSString *const TGRichLinkAttribute = @"TGRichLink";
NSString *const TGRichSpoilerAttribute = @"TGRichSpoiler";
NSString *const TGRichBlockAttribute = @"TGRichBlock";
NSString *const TGRichStrikeAttribute = @"TGRichStrike";
NSString *const TGRichCodeAttribute = @"TGRichCode";
NSString *const TGRichCustomEmojiAttribute = @"TGRichCustomEmoji";

NSString *const TGRichLinkKindKey = @"kind";
NSString *const TGRichLinkValueKey = @"value";

#pragma mark - fonts

static CTFontRef TGRichCreateMonoFont(CGFloat size) {
	static NSString *name = nil;
	if (!name) {
		NSArray *candidates = @[ @"Menlo-Regular", @"Courier", @"CourierNewPSMT" ];
		for (NSString *candidate in candidates) {
			if ([UIFont fontWithName:candidate size:12]) {
				name = candidate;
				break;
			}
		}
		if (!name)
			name = @"Courier";
	}
	return CTFontCreateWithName((__bridge CFStringRef)name, size, NULL);
}

#pragma mark - entities

static BOOL TGRichKindIsBlock(TDTextEntityTypeKind kind) {
	return kind == TDTextEntityTypeKindTextEntityTypePre || kind == TDTextEntityTypeKindTextEntityTypePreCode ||
		kind == TDTextEntityTypeKindTextEntityTypeBlockQuote ||
		kind == TDTextEntityTypeKindTextEntityTypeExpandableBlockQuote;
}

#pragma mark - building

static void TGRichApplyFonts(NSMutableAttributedString *string, uint8_t *mask,
	UIFont *base) {
	NSInteger length = string.length;
	NSInteger start = 0;
	while (start < length) {
		uint8_t flags = mask[start];
		NSInteger end = start + 1;
		while (end < length && mask[end] == flags)
			end++;
		if (flags) {
			CTFontRef font = NULL;
			if (flags & 4) {
				font = TGRichCreateMonoFont(base.pointSize - 1);
			} else {
				CTFontSymbolicTraits traits = 0;
				if (flags & 1)
					traits |= kCTFontBoldTrait;
				if (flags & 2)
					traits |= kCTFontItalicTrait;
				font = TGRichCreateFont(base, traits);
			}
			if (font) {
				[string addAttribute:(__bridge NSString *)kCTFontAttributeName
							   value:CFBridgingRelease(font)
							   range:NSMakeRange(start, end - start)];
			}
		}
		start = end;
	}
}

static NSDictionary *TGRichLinkValue(NSString *kind, NSString *value) {
	return @{TGRichLinkKindKey : kind ?: @"", TGRichLinkValueKey : value ?: @""};
}

NSAttributedString *TGRichTextBuild(NSString *text, NSArray<TDTextEntity *> *entities,
	TGRichTextPalette *palette,
	BOOL spoilersRevealed) {
	if (!text.length)
		return nil;
	if (!palette)
		palette = [TGRichTextPalette paletteWithFont:nil colour:nil linkColour:nil
										accentColour:nil];

	CTFontRef baseFont = TGRichCreateFont(palette.font, 0);
	NSMutableDictionary *baseAttributes = [NSMutableDictionary dictionary];
	if (baseFont) {
		[baseAttributes setObject:CFBridgingRelease(baseFont)
						   forKey:(__bridge NSString *)kCTFontAttributeName];
	}
	[baseAttributes setObject:(__bridge id)palette.textColour.CGColor
					   forKey:(__bridge NSString *)kCTForegroundColorAttributeName];

	NSMutableAttributedString *string =
		[[NSMutableAttributedString alloc] initWithString:text
											   attributes:baseAttributes];
	NSInteger length = string.length;
	if (!entities.count)
		return string;

	uint8_t *mask = calloc(length ?: 1, sizeof(uint8_t));
	if (!mask)
		return string;

	NSInteger blockIndex = 0;
	NSNumber *underline = @(kCTUnderlineStyleSingle);
	NSMutableArray *hidden = [NSMutableArray array];

	for (TDTextEntity *entity in entities) {
		NSInteger offset = entity.offset;
		NSInteger span = entity.length;
		if (offset < 0 || span <= 0 || (NSUInteger)offset >= length)
			continue;
		if ((NSUInteger)(offset + span) > length)
			span = (NSInteger)length - offset;
		NSRange range = NSMakeRange((NSUInteger)offset, (NSUInteger)span);
		TDTextEntityType *type = entity.type;
		TDTextEntityTypeKind kind = type.kind;

		if (kind == TDTextEntityTypeKindTextEntityTypeBold) {
			for (NSInteger i = range.location; i < NSMaxRange(range); i++)
				mask[i] |= 1;
			continue;
		}
		if (kind == TDTextEntityTypeKindTextEntityTypeItalic) {
			for (NSInteger i = range.location; i < NSMaxRange(range); i++)
				mask[i] |= 2;
			continue;
		}
		if (kind == TDTextEntityTypeKindTextEntityTypeCode) {
			for (NSInteger i = range.location; i < NSMaxRange(range); i++)
				mask[i] |= 4;
			[string addAttribute:TGRichCodeAttribute
						   value:(palette.codeBackgroundColour
										 ?: [UIColor colorWithWhite:0 alpha:0.06f])
				range:range];
			continue;
		}
		if (kind == TDTextEntityTypeKindTextEntityTypeUnderline) {
			[string addAttribute:(__bridge NSString *)kCTUnderlineStyleAttributeName
						   value:underline
						   range:range];
			continue;
		}
		if (kind == TDTextEntityTypeKindTextEntityTypeStrikethrough) {
			[string addAttribute:TGRichStrikeAttribute value:@YES range:range];
			continue;
		}
		if (kind == TDTextEntityTypeKindTextEntityTypeSpoiler) {
			[string addAttribute:TGRichSpoilerAttribute value:@YES range:range];
			if (!spoilersRevealed)
				[hidden addObject:[NSValue valueWithRange:range]];
			continue;
		}
		if (kind == TDTextEntityTypeKindTextEntityTypeCustomEmoji) {
			long long customEmojiId = ((TDTextEntityTypeCustomEmoji *)type).customEmojiId;
			if (customEmojiId != 0) {
				[string addAttribute:TGRichCustomEmojiAttribute
							   value:@(customEmojiId)
							   range:range];
			}
			continue;
		}
		if (TGRichKindIsBlock(kind)) {
			TGRichBlockSpec *spec = [[TGRichBlockSpec alloc] init];
			spec.code = kind == TDTextEntityTypeKindTextEntityTypePre ||
				kind == TDTextEntityTypeKindTextEntityTypePreCode;
			spec.language = kind == TDTextEntityTypeKindTextEntityTypePreCode
				? ((TDTextEntityTypePreCode *)type).language
				: nil;
			spec.collapsible = kind == TDTextEntityTypeKindTextEntityTypeExpandableBlockQuote;
			spec.index = blockIndex++;
			spec.tint = spec.code ? palette.accentColour : palette.accentColour;
			if (spec.code) {
				for (NSInteger i = range.location; i < NSMaxRange(range); i++)
					mask[i] |= 4;
			}
			[string addAttribute:TGRichBlockAttribute value:spec range:range];
			continue;
		}

		NSString *linkKind = nil;
		NSString *linkValue = nil;
		switch (kind) {
			case TDTextEntityTypeKindTextEntityTypeUrl:
				linkKind = @"url";
				linkValue = [text substringWithRange:range];
				break;
			case TDTextEntityTypeKindTextEntityTypeTextUrl:
				linkKind = @"url";
				linkValue = ((TDTextEntityTypeTextUrl *)type).url;
				break;
			case TDTextEntityTypeKindTextEntityTypeEmailAddress:
				linkKind = @"url";
				linkValue = [@"mailto:" stringByAppendingString:[text substringWithRange:range]];
				break;
			case TDTextEntityTypeKindTextEntityTypePhoneNumber:
				linkKind = @"phone";
				linkValue = [text substringWithRange:range];
				break;
			case TDTextEntityTypeKindTextEntityTypeMention:
				linkKind = @"mention";
				linkValue = [text substringWithRange:range];
				break;
			case TDTextEntityTypeKindTextEntityTypeMentionName:
				linkKind = @"user";
				linkValue = [@(((TDTextEntityTypeMentionName *)type).userId) stringValue];
				break;
			case TDTextEntityTypeKindTextEntityTypeHashtag:
			case TDTextEntityTypeKindTextEntityTypeCashtag:
				linkKind = @"hashtag";
				linkValue = [text substringWithRange:range];
				break;
			case TDTextEntityTypeKindTextEntityTypeBotCommand:
				linkKind = @"command";
				linkValue = [text substringWithRange:range];
				break;
			case TDTextEntityTypeKindTextEntityTypeBankCardNumber:
				linkKind = @"bankcard";
				linkValue = [text substringWithRange:range];
				break;
			case TDTextEntityTypeKindTextEntityTypeMediaTimestamp:
				linkKind = @"timestamp";
				linkValue = [@(((TDTextEntityTypeMediaTimestamp *)type).mediaTimestamp) stringValue];
				break;
			case TDTextEntityTypeKindTextEntityTypeBold:
			case TDTextEntityTypeKindTextEntityTypeItalic:
			case TDTextEntityTypeKindTextEntityTypeUnderline:
			case TDTextEntityTypeKindTextEntityTypeStrikethrough:
			case TDTextEntityTypeKindTextEntityTypeSpoiler:
			case TDTextEntityTypeKindTextEntityTypeCode:
			case TDTextEntityTypeKindTextEntityTypePre:
			case TDTextEntityTypeKindTextEntityTypePreCode:
			case TDTextEntityTypeKindTextEntityTypeBlockQuote:
			case TDTextEntityTypeKindTextEntityTypeExpandableBlockQuote:
			case TDTextEntityTypeKindTextEntityTypeCustomEmoji:
			case TDTextEntityTypeKindTextEntityTypeDateTime:
			case TDTextEntityTypeKindTextEntityTypeTonAddress:
			case TDTextEntityTypeKindUnknown:
				break;
		}

		if (!linkKind.length || !linkValue.length)
			continue;

		NSDictionary *linkDict = TGRichLinkValue(linkKind, linkValue);

		[string addAttribute:TGRichLinkAttribute
					   value:linkDict
					   range:range];
		[string addAttribute:(__bridge NSString *)kCTForegroundColorAttributeName
					   value:(__bridge id)palette.linkColour.CGColor
					   range:range];
		if (palette.underlineLinks) {
			[string addAttribute:(__bridge NSString *)kCTUnderlineStyleAttributeName
						   value:underline
						   range:range];
		}
	}

	for (NSValue *box in hidden) {
		[string addAttribute:(__bridge NSString *)kCTForegroundColorAttributeName
					   value:(__bridge id)[UIColor clearColor].CGColor
					   range:[box rangeValue]];
		[string removeAttribute:(__bridge NSString *)kCTUnderlineStyleAttributeName
						  range:[box rangeValue]];
	}

	TGRichApplyFonts(string, mask, palette.font);
	free(mask);
	return string;
}

