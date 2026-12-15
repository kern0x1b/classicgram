#import "TGMessageLayoutBuilder.h"
#import "TGChatLayoutMetrics.h"
#import "TGMessageLayout.h"
#import "TGMessageLayoutBuilder+Private.h"
#import "TGMessageLayout+Construction.h"
#import "TGMessageItem.h"
#import "TGLinkPreviewPresentation.h"
#import "TGChatLayoutContext.h"
#import "TGMessage.h"
#import "TGRichText.h"
#import "TGReactionPickerView.h"
#import <string.h>

const CGFloat kMessageLayoutBudgetReferenceWidth = 320.0f;

const CGFloat kMessageLayoutPadH = 10.0f;
const CGFloat kMessageLayoutPadV = 5.0f;
const CGFloat kMessageLayoutAvatarSide = 38.0f;
const CGFloat kMessageLayoutBubbleMinW = 40.0f;
const CGFloat kMessageLayoutCaptionMinWrapWidth = 120.0f;
static const CGFloat kMessageLayoutForwardLineSlack = 6.0f;
const CGFloat kMessageLayoutBubbleMinH = 31.0f;
const CGFloat kMessageLayoutBubbleMaxW = 244.0f;
const CGFloat kMessageLayoutBubbleTailOverhang = 6.0f;
const CGFloat kMessageLayoutForwardJumpSide = 24.0f;
const CGFloat kMessageLayoutForwardJumpGap = 4.0f;
const CGFloat kMessageLayoutDayRowHeight = 27.0f;
const CGFloat kMessageLayoutUnreadRowHeight = 34.0f;
const CGFloat kMessageLayoutSignatureHeight = 14.0f;
const CGFloat kMessageLayoutSignatureTopGap = 2.0f;
const CGFloat kMessageLayoutAudioPairHeight = 40.0f;
const CGFloat kMessageLayoutAudioClockGap = 10.0f;
const CGFloat kMessageLayoutAudioCoverDisc = 32.0f;
const CGFloat kMessageLayoutFileCellPairHeight = 38.0f;
const CGFloat kMessageLayoutAlbumGap = 2.0f;
const CGFloat kMessageLayoutMosaicMinTileSide = 68.0f;
const CGFloat kMessageLayoutPollRow = 30.0f;
const CGFloat kMessageLayoutChecklistRow = 26.0f;
const CGFloat kMessageLayoutChipsBubbleTopPad = 4.0f;
const CGFloat kMessageLayoutChipsBubbleBottomPad = 6.0f;
const CGFloat kMessageLayoutChipsBareTopPad = 6.0f;
const CGFloat kMessageLayoutChipsBareBottomPad = 2.0f;
const CGFloat kMessageLayoutRetinaPixel = 0.5f;
const CGFloat kMessageLayoutBudgetAtReference = 250.0f;
const CGFloat kMessageLayoutOutgoingTrim = 12.0f;
const CGFloat kMessageLayoutAvatarTrim = 40.0f;
const CGFloat kMessageLayoutSenderAvatarRadius = kMessageLayoutAvatarSide * 0.12f;
const CGFloat kMessageLayoutBubbleTailCap = 12.0f;
const CGFloat kMessageLayoutViewsEyeWidth = 12.0f;
const CGFloat kMessageLayoutViewsEyeHeight = 8.0f;
const CGFloat kMessageLayoutViewsEyeGap = 3.0f;
const CGFloat kMessageLayoutViewsTimeGap = 6.0f;
const CGFloat kMessageLayoutStampLineHeight = 14.0f;
const CGFloat kMessageLayoutLargeEmojiBaseSize = 94.0f;
const NSUInteger kMessageLayoutLargeEmojiTextLimit = 64;
const CGFloat kMessageLayoutSystemPlateHeight = 21.0f;
const CGFloat kMessageLayoutImageMax = 200.0f;
const CGFloat kMessageLayoutMapCardW = 220.0f;
const CGFloat kMessageLayoutMapCardH = 130.0f;
static const CGFloat kCommentsRowHeight = 32.0f;
static const CGFloat kCommentsTopPad = 4.0f;
static const CGFloat kCommentsBottomPad = 4.0f;
static const CGFloat kBareStampBand = 14.0f;
static const CGFloat kPreviewBar = 2.0f;
static const CGFloat kPreviewGap = 8.0f;
static const CGFloat kPreviewThumb = 52.0f;
static const CGFloat kPreviewLargeMax = 160.0f;
static const CGFloat kInstantHeight = 33.0f;

TGMessageLayoutComputed TGMessageLayoutComputedZero(void) {
	TGMessageLayoutComputed computed;
	memset(&computed, 0, sizeof(computed));
	return computed;
}

CGFloat TGMessageLayoutHeaderHeight(TGMessageItem *item) {
	CGFloat h = 0;
	if (item.opensNewDay)
		h += kMessageLayoutDayRowHeight;
	if (item.carriesUnreadBand)
		h += kMessageLayoutUnreadRowHeight;
	return h;
}

static CGSize TGMessageLayoutStickerFittedSize(CGSize source, BOOL animated) {
	CGFloat side = animated ? 180.0f : 184.0f;
	if (source.width < 1 || source.height < 1)
		return CGSizeMake(side, side);
	CGFloat scale = MIN(side / source.width, side / source.height);
	return CGSizeMake(floor(source.width * scale), floor(source.height * scale));
}

static CGFloat TGMessageLayoutMediaMaxSide(TGChatLayoutContext *context) {
	CGFloat budget = TGMessageLayoutBubbleWidthBudget(context);
	if (budget <= kMessageLayoutBubbleMaxW)
		return kMessageLayoutImageMax;
	return floor(kMessageLayoutImageMax * budget / kMessageLayoutBubbleMaxW);
}

static CGSize TGMessageLayoutDrawnSizeForImage(CGSize source, TGChatLayoutContext *context) {
	if (source.width < 1 || source.height < 1)
		return CGSizeZero;
	CGFloat side = TGMessageLayoutMediaMaxSide(context);
	CGFloat scale = MIN(side / source.width, side / source.height);
	scale = MIN(scale, 1.0f);
	return CGSizeMake(floor(source.width * scale), floor(source.height * scale));
}

static CGSize TGMessageLayoutReservedPictureSize(TGMessagePictureInputs inputs, TGChatLayoutContext *context) {
	if (inputs.videoNote)
		return CGSizeMake(178, 178);
	if (inputs.sticker)
		return TGMessageLayoutStickerFittedSize(CGSizeZero, NO);
	return TGMessageLayoutDrawnSizeForImage(CGSizeMake(800, 600), context);
}

CGSize TGMessageLayoutPictureDrawnSize(TGMessagePictureInputs inputs, TGChatLayoutContext *context) {
	if (inputs.tile.width >= 1 && inputs.tile.height >= 1)
		return inputs.tile;
	if (inputs.mapCard)
		return TGMessageLayoutDrawnSizeForImage(CGSizeMake(kMessageLayoutMapCardW, kMessageLayoutMapCardH), context);
	if (inputs.sticker)
		return TGMessageLayoutStickerFittedSize(inputs.declared, NO);
	if (inputs.declared.width >= 1 && inputs.declared.height >= 1)
		return TGMessageLayoutDrawnSizeForImage(inputs.declared, context);
	return TGMessageLayoutReservedPictureSize(inputs, context);
}

CGSize TGMessageLayoutPictureSize(TGMessagePictureInputs inputs, TGChatLayoutContext *context) {
	if (inputs.mapCard)
		return TGMessageLayoutDrawnSizeForImage(CGSizeMake(kMessageLayoutMapCardW, kMessageLayoutMapCardH), context);
	if (inputs.burnsOnOpening)
		return CGSizeZero;
	if (inputs.sticker) {
		CGSize source = inputs.declared;
		if (source.width < 1 || source.height < 1)
			source = inputs.loaded;
		return TGMessageLayoutStickerFittedSize(source, NO);
	}
	if (inputs.declared.width >= 1 && inputs.declared.height >= 1)
		return TGMessageLayoutDrawnSizeForImage(inputs.declared, context);
	if (inputs.loaded.width >= 1 && inputs.loaded.height >= 1)
		return TGMessageLayoutDrawnSizeForImage(inputs.loaded, context);
	if (inputs.carriesPicture)
		return TGMessageLayoutReservedPictureSize(inputs, context);
	return CGSizeZero;
}

CGFloat TGGapUnderMedia(CGSize body) {
	return body.height > 0 ? 4 : 0;
}

CGFloat TGMessageLayoutBubbleWidthBudget(TGChatLayoutContext *context) {
	if (!context.wideLayout)
		return kMessageLayoutBubbleMaxW;

	CGFloat width = context.tableWidth;
	if (width <= kMessageLayoutBudgetReferenceWidth)
		return kMessageLayoutBubbleMaxW;

	return floor(width * (kMessageLayoutBudgetAtReference / kMessageLayoutBudgetReferenceWidth)) - kMessageLayoutBubbleTailOverhang;
}

TGMessageLayoutStampPlate TGMessageLayoutStampPlateMake(NSString *countText,
	NSString *timeText,
	UIFont *font,
	CGFloat tickWidth,
	CGFloat leadPad,
	CGFloat trailPad) {
	TGMessageLayoutStampPlate plate;
	memset(&plate, 0, sizeof(plate));
	plate.leadPad = leadPad;
	plate.trailPad = trailPad;
	plate.showsViews = countText.length > 0;
	plate.showsTicks = tickWidth > 0;
	plate.timeWidth = ceil([timeText sizeWithFont:font].width) + 1;

	if (plate.showsViews) {
		plate.eyeWidth = kMessageLayoutViewsEyeWidth;
		plate.eyeGap = kMessageLayoutViewsEyeGap;
		plate.countWidth = ceil([countText sizeWithFont:font].width) + 1;
		plate.countGap = kMessageLayoutViewsTimeGap;
	}
	if (plate.showsTicks) {
		plate.tickGap = 4.0f;
		plate.tickWidth = tickWidth;
	}

	CGFloat x = leadPad;
	plate.eyeOffset = x;
	if (plate.showsViews)
		x += plate.eyeWidth + plate.eyeGap;
	plate.countOffset = x;
	if (plate.showsViews)
		x += plate.countWidth + plate.countGap;
	plate.timeOffset = x;
	x += plate.timeWidth;
	if (plate.showsTicks)
		x += plate.tickGap;
	plate.tickOffset = x;
	if (plate.showsTicks)
		x += plate.tickWidth;
	plate.width = x + trailPad;
	return plate;
}

CGFloat TGMessageLayoutStampGutterWidth(NSString *viewCountText,
	NSString *stampText,
	BOOL outgoing,
	TGChatLayoutContext *context) {
	CGFloat widestTick = MAX(16.0f, context.metrics.checksSize.width);

	TGMessageLayoutStampPlate plate = TGMessageLayoutStampPlateMake(
		viewCountText, stampText, [UIFont systemFontOfSize:11],
		outgoing ? widestTick : 0, outgoing ? 5 : 10, outgoing ? 8 : 6);
	return plate.width + (outgoing ? 12.5f : 12.0f);
}

CGRect TGMessageLayoutAvatarFrame(CGRect bubble, BOOL outgoing) {
	CGFloat x = outgoing
		? (CGRectGetMaxX(bubble) + kMessageLayoutBubbleTailOverhang)
		: (CGRectGetMinX(bubble) - kMessageLayoutAvatarSide - kMessageLayoutBubbleTailOverhang);
	return CGRectMake(x, CGRectGetMaxY(bubble) - kMessageLayoutAvatarSide - 1,
		kMessageLayoutAvatarSide, kMessageLayoutAvatarSide);
}

BOOL TGMessageLayoutRowIsAvatarIndented(TGMessageItem *item, __unused TGChatLayoutContext *context) {
	return item.senderDisplayName.length > 0 ||
		item.forwardAvatarUserId != 0 ||
		item.forwardAvatarChatId != 0;
}

CGFloat TGMessageLayoutMaxBubbleWidthFor(TGMessageBubbleWidthInputs inputs, TGChatLayoutContext *context) {
	CGFloat w = TGMessageLayoutBubbleWidthBudget(context);
	if (inputs.outgoing)
		w -= kMessageLayoutOutgoingTrim;
	else if (inputs.avatarIndented)
		w -= kMessageLayoutAvatarTrim;

	if (inputs.forwardOriginIsReachable)
		w -= (kMessageLayoutForwardJumpSide + kMessageLayoutForwardJumpGap);

	CGFloat table = context.tableWidth;
	if (table > 1)
		w = MIN(w, table - TGMessageLayoutStampGutterWidth(inputs.viewCountText, inputs.stampText, inputs.outgoing, context));

	return MAX(w, kMessageLayoutBubbleMinW);
}

CGFloat TGMessageLayoutMaxBubbleWidth(TGMessageItem *item, TGChatLayoutContext *context) {
	TGMessageBubbleWidthInputs inputs = {
		item.message.outgoing,
		TGMessageLayoutRowIsAvatarIndented(item, context),
		item.forwardOriginIsReachable,
		item.viewCountText,
		item.stampText,
	};
	return TGMessageLayoutMaxBubbleWidthFor(inputs, context);
}

CGFloat TGMessageLayoutHeadDecorationHeight(TGMessageItem *item) {
	CGFloat h = 0;
	if (item.forwardDisplayName.length)
		h += 18;
	if (item.quoteBodyText.length)
		h += 38;
	return h;
}

CGFloat TGMessageLayoutSignatureBlockHeight(TGMessageItem *item) {
	return item.signatureText.length ? (kMessageLayoutSignatureHeight + kMessageLayoutSignatureTopGap) : 0;
}

TGMessageLayoutReactionGeometry TGMessageLayoutReactionBlock(TGMessageItem *item,
	TGChatLayoutContext *context,
	CGFloat contentBottom,
	CGFloat boxWidth,
	CGFloat inset,
	BOOL rightAligned,
	BOOL sitsOnWallpaper) {
	TGMessageLayoutReactionGeometry block;
	block.present = NO;
	block.frame = CGRectZero;
	block.height = 0;
	if (item.message.service)
		return block;

	CGSize row = item.reactionRowSize;
	if (row.height < 1) {
		if (!item.reactionChips.count && !item.message.reactionsSummaryText.length)
			return block;
		row = CGSizeMake(MAX(boxWidth - 2 * inset, 40), context.metrics.reactionRowHeight);
	}

	CGFloat topPad = sitsOnWallpaper ? kMessageLayoutChipsBareTopPad : kMessageLayoutChipsBubbleTopPad;
	CGFloat bottomPad = sitsOnWallpaper ? kMessageLayoutChipsBareBottomPad : kMessageLayoutChipsBubbleBottomPad;

	block.present = YES;
	block.height = topPad + row.height + bottomPad;
	block.frame = CGRectMake(
		rightAligned ? (boxWidth - inset - row.width) : inset,
		contentBottom + topPad, row.width, row.height);
	return block;
}

CGFloat TGMessageLayoutReactionsBlockHeight(TGMessageItem *item, TGChatLayoutContext *context, BOOL sitsOnWallpaper) {
	return TGMessageLayoutReactionBlock(item, context, 0, 0, 0, NO, sitsOnWallpaper).height;
}

TGMessageLayoutReactionGeometry TGMessageLayoutCommentsBlock(TGMessageItem *item,
	CGFloat contentBottom,
	CGFloat boxWidth,
	CGFloat inset) {
	TGMessageLayoutReactionGeometry block;
	block.present = NO;
	block.frame = CGRectZero;
	block.height = 0;
	if (!item.message.channelPost || !item.hasCommentThread)
		return block;

	block.present = YES;
	block.height = kCommentsTopPad + kCommentsRowHeight + kCommentsBottomPad;
	block.frame = CGRectMake(inset, contentBottom + kCommentsTopPad,
		MAX(boxWidth - 2 * inset, 40), kCommentsRowHeight);
	return block;
}

CGFloat TGMessageLayoutCommentsBlockHeight(TGMessageItem *item) {
	return TGMessageLayoutCommentsBlock(item, 0, 0, 0).height;
}

CGFloat TGMessageLayoutBubbleBottomPad(TGMessageItem *item,
	TGChatLayoutContext *context,
	BOOL sitsOnWallpaper,
	CGFloat otherwise) {
	CGFloat footer = TGMessageLayoutReactionsBlockHeight(item, context, sitsOnWallpaper) +
		TGMessageLayoutCommentsBlockHeight(item);
	return footer > 0 ? 0 : otherwise;
}

CGFloat TGMessageLayoutBareBoxTailHeight(TGMessageItem *item, TGChatLayoutContext *context, BOOL sitsOnWallpaper) {
	CGFloat block = TGMessageLayoutReactionsBlockHeight(item, context, sitsOnWallpaper);
	return block > 0 ? block : kBareStampBand;
}

CGFloat TGMessageLayoutBareStampBoxHeight(TGMessageItem *item,
	TGChatLayoutContext *context,
	CGFloat artSide,
	BOOL sitsOnWallpaper) {
	return artSide + (TGMessageLayoutReactionsBlockHeight(item, context, sitsOnWallpaper) > 0 ? 0 : kBareStampBand);
}

CGSize TGMessageLayoutLinkPreviewSize(TGMessageItem *item, TGChatLayoutContext *context) {
	TGLinkPreviewPresentation *preview = item.linkPreview;
	if (!preview || !preview.url.length)
		return CGSizeZero;

	CGFloat maxWidth = TGMessageLayoutMaxBubbleWidth(item, context) - 2 * kMessageLayoutPadH;
	CGSize imageSize = item.linkPreviewImageSize;
	BOOL hasImage = imageSize.width >= 1 && imageSize.height >= 1;

	CGFloat columnX = kPreviewBar + kPreviewGap;
	CGFloat columnW = maxWidth - columnX;
	BOOL large = hasImage && preview.hasLargeMedia && preview.showLargeMedia;
	BOOL smallThumb = hasImage && !large;
	CGFloat textW = smallThumb ? columnW - kPreviewThumb - 6 : columnW;
	if (textW < 40)
		textW = columnW;

	CGFloat textH = 0;
	if (preview.siteName.length)
		textH += 17;
	NSString *title = preview.title;
	if ([title length]) {
		CGSize s = [title sizeWithFont:[UIFont boldSystemFontOfSize:14]
					 constrainedToSize:CGSizeMake(textW, 32)
						 lineBreakMode:NSLineBreakByWordWrapping];
		textH += MIN(s.height, 32);
	}
	NSString *body = preview.bodyText;
	if ([body length]) {
		CGSize s = [body sizeWithFont:[UIFont systemFontOfSize:14]
					constrainedToSize:CGSizeMake(textW, 32)
						lineBreakMode:NSLineBreakByWordWrapping];
		textH += MIN(s.height, 32);
	}

	CGFloat height = textH;
	if (smallThumb)
		height = MAX(height, kPreviewThumb);
	if (large) {
		CGFloat largeHeight = imageSize.width >= 1
			? MIN(imageSize.height * (columnW / imageSize.width), kPreviewLargeMax)
			: 0;
		height += largeHeight + 5;
	}
	if (height < 1)
		return CGSizeZero;
	if (preview.hasInstantView)
		height += 8 + kInstantHeight;

	CGFloat width = (large || smallThumb) ? maxWidth : columnX + textW;
	return CGSizeMake(width, ceil(height));
}

CGFloat TGMessageLayoutFootDecorationHeight(TGMessageItem *item,
	TGChatLayoutContext *context,
	BOOL sitsOnWallpaper) {
	CGFloat h = 0;
	CGFloat previewH = TGMessageLayoutLinkPreviewSize(item, context).height;
	if (previewH > 0)
		h += previewH + 6;
	h += TGMessageLayoutSignatureBlockHeight(item);
	h += TGMessageLayoutReactionsBlockHeight(item, context, sitsOnWallpaper);
	h += TGMessageLayoutCommentsBlockHeight(item);
	return h;
}

CGFloat TGMessageLayoutDecorationHeight(TGMessageItem *item,
	TGChatLayoutContext *context,
	BOOL sitsOnWallpaper) {
	return TGMessageLayoutHeadDecorationHeight(item) +
		TGMessageLayoutFootDecorationHeight(item, context, sitsOnWallpaper);
}

UIFont *TGMessageLayoutBodyFont(TGMessageItem *item, TGChatLayoutContext *context) {
	(void)item;
	return [UIFont systemFontOfSize:context.baseFontSize];
}

static BOOL TGIsEmojiPiece(NSString *piece) {
	if (!piece.length)
		return NO;
	unichar high = [piece characterAtIndex:0];
	UTF32Char code = high;
	if (high >= 0xD800 && high <= 0xDBFF && piece.length > 1) {
		unichar low = [piece characterAtIndex:1];
		code = ((high - 0xD800) * 0x400) + (low - 0xDC00) + 0x10000;
	}
	if (code >= 0x1F000 && code <= 0x1FAFF)
		return YES;
	if (code >= 0x2600 && code <= 0x27BF)
		return YES;
	if (code >= 0x2B00 && code <= 0x2BFF)
		return YES;
	if (code >= 0x2190 && code <= 0x21FF)
		return YES;
	if (code >= 0xFE00 && code <= 0xFE0F)
		return YES;
	if (code == 0x200D || code == 0x203C || code == 0x2049)
		return YES;
	if (code == 0x00A9 || code == 0x00AE)
		return YES;
	if (code >= 0x2122 && code <= 0x2199)
		return YES;
	return NO;
}

NSInteger TGMessageLayoutLargeEmojiCount(NSString *text, TGMessageLargeEmojiInputs inputs) {
	if (!inputs.enabled || !inputs.plainText || inputs.service || inputs.quoted || inputs.forwarded || inputs.previewed)
		return 0;
	NSString *trimmed = [text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	return TGMessageLayoutOnlyEmojiCount(trimmed);
}

NSInteger TGMessageLayoutOnlyEmojiCount(NSString *text) {
	if (!text.length || text.length > kMessageLayoutLargeEmojiTextLimit)
		return 0;
	__block NSInteger count = 0;
	__block BOOL onlyEmoji = YES;
	[text enumerateSubstringsInRange:NSMakeRange(0, text.length)
							 options:NSStringEnumerationByComposedCharacterSequences
						  usingBlock:^(NSString *piece, NSRange range,
							  NSRange enclosing, BOOL *stop) {
							  if (!TGIsEmojiPiece(piece)) {
								  onlyEmoji = NO;
								  *stop = YES;
								  return;
							  }
							  count++;
						  }];
	return onlyEmoji ? count : 0;
}

CGFloat TGMessageLayoutLargeEmojiFontSize(NSInteger count) {
	static const CGFloat multipliers[] = {
		1.0f, 0.84f, 0.69f, 0.53f, 0.46f, 0.38f, 0.32f, 0.27f, 0.24f};
	const NSInteger known = (NSInteger)(sizeof(multipliers) / sizeof(multipliers[0]));
	CGFloat multiplier = (count >= 1 && count <= known)
		? multipliers[count - 1]
		: 0.21f;
	return floor(kMessageLayoutLargeEmojiBaseSize * multiplier);
}

UIFont *TGMessageLayoutBareEmojiFont(NSString *text) {
	return [UIFont systemFontOfSize:TGMessageLayoutLargeEmojiFontSize(MAX(TGMessageLayoutOnlyEmojiCount(text), 1))];
}

CGFloat TGMessageLayoutCaptionWidthCapFor(TGMessageContentKind kind, CGSize mosaic, CGSize picture) {
	if (mosaic.height > 0)
		return mosaic.width >= kMessageLayoutCaptionMinWrapWidth ? mosaic.width : 0;
	BOOL captioned = kind == TGMessageContentKindPhoto || kind == TGMessageContentKindVideo ||
		kind == TGMessageContentKindAnimation;
	if (captioned && picture.width >= kMessageLayoutCaptionMinWrapWidth)
		return picture.width;
	return 0;
}

CGFloat TGMessageLayoutBodyMaxWidth(CGFloat bubbleWidth, TGMessageContentKind kind, CGSize mosaic, CGSize picture) {
	CGFloat maxW = floor(bubbleWidth - 2 * kMessageLayoutPadH);
	CGFloat cap = TGMessageLayoutCaptionWidthCapFor(kind, mosaic, picture);
	if (cap > 0)
		maxW = MIN(maxW, cap);
	return maxW;
}

CGFloat TGMessageLayoutBodyMaxWidthForItem(TGMessageItem *item, TGChatLayoutContext *context) {
	return TGMessageLayoutBodyMaxWidth(TGMessageLayoutMaxBubbleWidth(item, context),
		item.message.kind, item.mosaicSize, item.pictureSize);
}

CGSize TGMessageLayoutBodySize(TGMessageItem *item, TGChatLayoutContext *context) {
	NSString *text = item.bodyText;
	if (!text.length)
		return CGSizeZero;
	if (item.bodyRichLayout)
		return item.bodyRichLayout.size;
	CGFloat maxW = TGMessageLayoutBodyMaxWidthForItem(item, context);
	return context.metrics.measureText(text, TGMessageLayoutBodyFont(item, context),
		CGSizeMake(maxW, 10000), NSLineBreakByWordWrapping, 0);
}

CGFloat TGMessageLayoutSignatureWidth(TGMessageItem *item) {
	NSString *line = item.signatureText;
	if (!line.length)
		return 0;
	return ceil([line sizeWithFont:[UIFont systemFontOfSize:11]].width);
}

CGSize TGMessageLayoutTranscriptSize(TGMessageItem *item, TGChatLayoutContext *context) {
	NSString *text = item.transcriptText;
	if (!text.length)
		return CGSizeZero;
	CGFloat maxW = floor(TGMessageLayoutMaxBubbleWidth(item, context) - 2 * kMessageLayoutPadH);
	if (maxW < 40)
		return CGSizeZero;
	CGSize measured = [text sizeWithFont:[UIFont systemFontOfSize:14]
					   constrainedToSize:CGSizeMake(maxW, 10000)
						   lineBreakMode:NSLineBreakByWordWrapping];
	return CGSizeMake(ceil(measured.width), ceil(measured.height) + 8);
}

CGFloat TGMessageLayoutForwardLineWidth(TGMessageItem *item) {
	NSString *name = item.forwardDisplayName;
	if (!name.length)
		return 0;
	CGFloat prefix = [item.forwardLinePrefix sizeWithFont:[UIFont systemFontOfSize:13]].width;
	CGFloat named = [name sizeWithFont:[UIFont boldSystemFontOfSize:13]].width;
	return ceil(prefix + named) + kMessageLayoutForwardLineSlack;
}

CGFloat TGMessageLayoutGenericBubbleWidth(TGMessageItem *item,
	TGChatLayoutContext *context,
	CGSize body,
	CGSize picture,
	BOOL isVoice) {
	CGFloat contentW = MAX(body.width, picture.width);
	BOOL hasThumb = item.quoteThumbnailSize.width > 0 && item.quoteThumbnailSize.height > 0;
	if (item.quoteBodyText.length > 0)
		contentW = MAX(contentW, hasThumb ? 200 : 170);
	if (item.forwardDisplayName.length > 0)
		contentW = MAX(contentW, TGMessageLayoutForwardLineWidth(item));
	if (item.reactionChips.count)
		contentW = MAX(contentW, item.reactionRowSize.width);
	CGSize previewSize = TGMessageLayoutLinkPreviewSize(item, context);
	if (previewSize.height > 0)
		contentW = MAX(contentW, previewSize.width);
	contentW = MAX(contentW, TGMessageLayoutSignatureWidth(item));

	if (isVoice) {
		CGSize transcript = TGMessageLayoutTranscriptSize(item, context);
		contentW = MAX(MAX(190, transcript.width),
			item.reactionChips.count ? item.reactionRowSize.width : 0);
	}

	if (item.senderDisplayName.length) {
		CGFloat nameW = ceil([item.senderDisplayName
							sizeWithFont:[UIFont boldSystemFontOfSize:13]]
								.width) +
			4;
		contentW = MAX(contentW, nameW);
	}

	CGFloat maxBubbleW = TGMessageLayoutMaxBubbleWidth(item, context);
	CGFloat bubbleW = MAX(contentW + 2 * kMessageLayoutPadH,
		kMessageLayoutBubbleMinW - kMessageLayoutBubbleTailOverhang);
	return MIN(bubbleW, maxBubbleW);
}

static const CGFloat kForwardJumpSlop = 4.0f;

static CGRect TGMessageLayoutForwardJumpFrame(CGRect anchor, BOOL outgoing) {
	CGFloat plateX = outgoing
		? (CGRectGetMinX(anchor) - kMessageLayoutForwardJumpGap - kMessageLayoutForwardJumpSide)
		: (CGRectGetMaxX(anchor) + kMessageLayoutForwardJumpGap);
	CGFloat plateY = CGRectGetMidY(anchor) - kMessageLayoutForwardJumpSide / 2;
	return CGRectInset(CGRectMake(plateX, plateY,
						   kMessageLayoutForwardJumpSide, kMessageLayoutForwardJumpSide),
		-kForwardJumpSlop, -kForwardJumpSlop);
}

TGMessageLayoutStampGeometry TGMessageLayoutPlaceStampBesideBox(TGMessageItem *item,
	TGChatLayoutContext *context,
	CGRect box,
	BOOL outgoing) {
	TGMessageLayoutStampGeometry geo;
	memset(&geo, 0, sizeof(geo));

	NSString *stampText = item.stampText;
	if (!stampText.length) {
		CGRect stampless = CGRectMake(
			outgoing ? CGRectGetMinX(box) : CGRectGetMaxX(box),
			CGRectGetMaxY(box) - 25 - kMessageLayoutRetinaPixel, 0, 21);
		if (item.forwardOriginIsReachable) {
			geo.showsForwardJump = YES;
			geo.forwardJump = TGMessageLayoutForwardJumpFrame(stampless, outgoing);
		}
		return geo;
	}

	BOOL showsTicks = outgoing;
	CGSize tickSize = showsTicks ? context.metrics.checksSize : CGSizeZero;
	TGMessageLayoutStampPlate plate = TGMessageLayoutStampPlateMake(
		item.viewCountText, stampText, [UIFont systemFontOfSize:11],
		showsTicks ? tickSize.width : 0, outgoing ? 5 : 10, outgoing ? 8 : 6);

	CGFloat dateY = CGRectGetMaxY(box) - 22;
	CGRect badge = CGRectMake(
		outgoing ? (CGRectGetMinX(box) - 2 - kMessageLayoutRetinaPixel - plate.width)
				 : (CGRectGetMaxX(box) + 2),
		dateY - 3 - kMessageLayoutRetinaPixel, plate.width, 21);

	CGFloat run = item.forwardOriginIsReachable
		? (kMessageLayoutForwardJumpSide + kMessageLayoutForwardJumpGap)
		: 0;
	CGFloat runLeft = badge.origin.x - (outgoing ? run : 0);
	CGFloat runRight = CGRectGetMaxX(badge) + (outgoing ? 0 : run);
	CGFloat over = runRight - (context.tableWidth - 2);
	if (over > 0) {
		badge.origin.x -= over;
		runLeft -= over;
	}
	if (runLeft < 2)
		badge.origin.x += 2 - runLeft;

	geo.showsStamp = YES;
	geo.platePlate = badge;
	geo.plateTime = CGRectMake(badge.origin.x + plate.timeOffset, dateY,
		plate.timeWidth, kMessageLayoutStampLineHeight);
	geo.showsViews = plate.showsViews;
	if (plate.showsViews) {
		geo.plateEye = CGRectMake(badge.origin.x + plate.eyeOffset,
			dateY + floor((kMessageLayoutStampLineHeight - kMessageLayoutViewsEyeHeight) / 2),
			plate.eyeWidth, kMessageLayoutViewsEyeHeight);
		geo.plateViews = CGRectMake(badge.origin.x + plate.countOffset, dateY,
			plate.countWidth, kMessageLayoutStampLineHeight);
	}
	geo.showsTicks = plate.showsTicks;
	if (plate.showsTicks) {
		geo.plateTicks = CGRectMake(badge.origin.x + plate.tickOffset,
			CGRectGetMidY(badge) - tickSize.height / 2,
			tickSize.width, tickSize.height);
	}

	if (item.forwardOriginIsReachable) {
		geo.showsForwardJump = YES;
		geo.forwardJump = TGMessageLayoutForwardJumpFrame(badge, outgoing);
	}
	return geo;
}

TGMessageLayoutComputed TGMessageLayoutWithBesideStamp(TGMessageLayoutComputed computed,
	TGMessageItem *item,
	TGChatLayoutContext *context,
	CGRect box,
	BOOL outgoing) {
	TGMessageLayoutStampGeometry stamp = TGMessageLayoutPlaceStampBesideBox(item, context, box, outgoing);
	if (stamp.showsStamp) {
		computed.row.platePlate = stamp.platePlate;
		computed.row.plateTime = stamp.plateTime;
		if (stamp.showsViews) {
			computed.row.plateViews = stamp.plateViews;
			computed.row.plateEye = stamp.plateEye;
			computed.parts |= TGMessageLayoutPartPlateViews;
		}
		if (stamp.showsTicks) {
			computed.row.plateTicks = stamp.plateTicks;
			computed.parts |= TGMessageLayoutPartPlateTicks;
		}
	}
	if (stamp.showsForwardJump) {
		computed.row.forwardJump = stamp.forwardJump;
		computed.parts |= TGMessageLayoutPartForwardJump;
	}

	return computed;
}

TGMessageLayoutComputed TGMessageLayoutWithReactions(TGMessageLayoutComputed computed, TGMessageLayoutReactionGeometry reactions) {
	if (reactions.present) {
		computed.bubble.reactions = reactions.frame;
		computed.parts |= TGMessageLayoutPartReactions;
	}
	return computed;
}

UIImage *TGMessageLayoutBubbleArtwork(BOOL tall, BOOL outgoing) {
	NSString *name = outgoing ? @"Msg_Out" : @"Msg_In";
	if (tall)
		name = [name stringByAppendingString:@"_High"];
	UIImage *art = [UIImage imageNamed:name];
	if (!art)
		return nil;
	if (tall) {
		CGFloat rightCap = art.size.width - (outgoing ? 17 : 23) - 1;
		CGFloat topCap = art.size.height - kMessageLayoutBubbleTailCap - 1;
		return [art resizableImageWithCapInsets:
				UIEdgeInsetsMake(MAX(topCap, 0), outgoing ? 17 : 23,
					kMessageLayoutBubbleTailCap, MAX(rightCap, 0))];
	}
	return [art stretchableImageWithLeftCapWidth:(outgoing ? 15 : 20) topCapHeight:9];
}

BOOL TGMessageLayoutBubbleArtworkExists(BOOL tall, BOOL outgoing) {
	NSString *name = outgoing ? @"Msg_Out" : @"Msg_In";
	if (tall)
		name = [name stringByAppendingString:@"_High"];
	return [UIImage imageNamed:name] != nil;
}

@implementation TGMessageLayoutBuilder

+ (TGMessageLayout *)layoutForItem:(TGMessageItem *)item
						   context:(TGChatLayoutContext *)context {
	TGMessageLayoutComputed computed = TGMessageLayoutComputedZero();

	switch (item.cellKind) {
		case TGBubbleCellKindEmpty:
			NSAssert(NO, @"TGMessageLayoutBuilder has no layout for an empty row");
			break;
		case TGBubbleCellKindService:
			computed = TGMessageLayoutBuildService(item, context);
			break;
		case TGBubbleCellKindText:
			computed = TGMessageLayoutBuildText(item, context);
			break;
		case TGBubbleCellKindPhoto:
			computed = TGMessageLayoutBuildPhoto(item, context);
			break;
		case TGBubbleCellKindFile:
			computed = TGMessageLayoutBuildFile(item, context);
			break;
		case TGBubbleCellKindVoice:
			computed = TGMessageLayoutBuildVoice(item, context);
			break;
		case TGBubbleCellKindSticker:
			computed = TGMessageLayoutBuildSticker(item, context);
			break;
		case TGBubbleCellKindAnimatedSticker:
			computed = TGMessageLayoutBuildAnimatedSticker(item, context);
			break;
		case TGBubbleCellKindBareEmoji:
			computed = TGMessageLayoutBuildBareEmoji(item, context);
			break;
		case TGBubbleCellKindVideoNote:
			computed = TGMessageLayoutBuildVideoNote(item, context);
			break;
		case TGBubbleCellKindAlbum:
			computed = TGMessageLayoutBuildAlbum(item, context);
			break;
		case TGBubbleCellKindPoll:
			computed = TGMessageLayoutBuildPoll(item, context);
			break;
		case TGBubbleCellKindChecklist:
			computed = TGMessageLayoutBuildChecklist(item, context);
			break;
		case TGBubbleCellKindCall:
			computed = TGMessageLayoutBuildCall(item, context);
			break;
		case TGBubbleCellKindRichMessage:
			computed = TGMessageLayoutBuildRichMessage(item, context);
			break;
		case TGBubbleCellKindLocation:
			computed = TGMessageLayoutBuildLocation(item, context);
			break;
	}

	CGFloat headerHeight = TGMessageLayoutHeaderHeight(item);
	if (item.opensNewDay)
		computed.parts |= TGMessageLayoutPartDayPlate;
	if (item.carriesUnreadBand)
		computed.parts |= TGMessageLayoutPartUnreadBand;
	if (context.selecting && !item.message.service)
		computed.row.selectionCheck = CGRectMake(2, (computed.messageHeight - 26) / 2, 26, 26);

	TGMessageLayout *layout = [TGMessageLayout alloc];
	layout = [layout initWithHeaderHeight:headerHeight
							messageHeight:computed.messageHeight
									parts:computed.parts
									  row:computed.row
								   bubble:computed.bubble
					   bubbleCornerRadius:computed.bubbleCornerRadius
						bubbleBorderWidth:computed.bubbleBorderWidth
							   isOutgoing:item.message.outgoing
						  sitsOnWallpaper:computed.sitsOnWallpaper
							 repeatedRows:computed.repeatedRows
									count:computed.repeatedRowCount];
	return layout;
}

@end
