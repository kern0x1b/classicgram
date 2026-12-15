#import "TGInstantViewItemBuilder.h"
#import "TGCustomEmojiImageSource.h"
#import "TGInstantViewController.h"
#import "TGInstantViewCellCatalogue.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTheme.h"
#import "TGRichText.h"
#import "TGEmoji.h"
#import "TGHexColour.h"
#import "TGPageBlocks.h"
#import "TDLib.h"

static const CGFloat kPreviewBar = 2.0f;

@interface TGInstantViewItemBuilder ()
+ (TGInstantViewRowKind)rowKindForBlock:(TDPageBlock *)block;
@end

@implementation TGInstantViewItemBuilder

+ (TGInstantViewRowKind)rowKindForBlock:(TDPageBlock *)block {
	if (block.kind == TDPageBlockKindPageBlockDivider)
		return TGInstantViewRowKindDivider;
	if ([TGInstantViewController blockIsMedia:block])
		return TGInstantViewRowKindMedia;
	if (![TGInstantViewController blockIsText:block])
		return TGInstantViewRowKindUnsupported;
	return TGInstantViewRowKindText;
}

+ (TGInstantViewItem *)itemFromBlock:(TDPageBlock *)block height:(CGFloat)height width:(CGFloat)width {
	TGInstantViewRowKind kind = [self rowKindForBlock:block];
	NSString *reuseIdentifier = [TGInstantViewCellCatalogue reuseIdentifierForKind:kind];
	Class cellClass = [TGInstantViewCellCatalogue cellClassForKind:kind];

	BOOL barHidden = YES;
	CGRect barFrame = CGRectZero;
	UIColor *barColour = nil;
	long long photoFileId = 0;
	CGRect pictureFrame = CGRectZero;
	UIColor *pictureEmptyColour = TGColourFromHex(0xEEF1F4);
	BOOL captionHidden = YES;
	NSString *captionText = nil;
	CGRect captionFrame = CGRectZero;
	BOOL bodyHidden = YES;
	NSString *bodyText = nil;
	UIFont *bodyFont = nil;
	UIColor *bodyTextColour = nil;
	UIColor *bodyBackgroundColour = nil;
	CGRect bodyFrame = CGRectZero;
	TGRichTextLayout *bodyRichLayout = nil;
	UIColor *cellBackgroundColour = [UIColor whiteColor];

	if (kind == TGInstantViewRowKindDivider) {
		barHidden = NO;
		barColour = [[TGTheme shared] separatorColour];
		barFrame = CGRectMake(15, 8, width - 30, 1);
	} else if (kind == TGInstantViewRowKindMedia) {
		NSNumber *fileId = TGPageMediaFileId(block);
		photoFileId = fileId.longLongValue;
		NSString *text = TGPageRichText(TGPageMediaCaptionText(block), nil);
		CGFloat captionH = 0;
		if (text.length) {
			CGSize s = [text sizeWithFont:[UIFont systemFontOfSize:13]
						constrainedToSize:CGSizeMake(width - 30, 200)
							lineBreakMode:NSLineBreakByWordWrapping];
			captionH = s.height + 6;
		}
		CGFloat pictureH = MAX(0, height - captionH - 11);
		pictureFrame = CGRectMake(0, 5, width, pictureH);
		if (text.length) {
			captionHidden = NO;
			captionText = text;
			captionFrame = CGRectMake(15, 5 + pictureH + 6, width - 30, captionH - 6);
		}
	} else if (kind == TGInstantViewRowKindUnsupported) {
		bodyHidden = NO;
		bodyFont = [UIFont systemFontOfSize:15];
		bodyTextColour = TGColourFromHex(0x141617);
		NSString *title = TGPageRichText(TGPageBlockText(block), nil);
		bodyText = title.length
			? TGStr_Chat_TapToOpenInSafari(title)
			: TGStr_Chat_TapToOpenInSafariGeneric();
		bodyFrame = CGRectMake(15, 8, width - 30, 50);
		cellBackgroundColour = TGColourFromHex(0xEEF1F4);
	} else {
		NSString *text = [TGInstantViewController textOfBlock:block];
		CGFloat inset = 15;
		if (block.kind == TDPageBlockKindPageBlockBlockQuote || block.kind == TDPageBlockKindPageBlockPullQuote) {
			inset += 10;
			barHidden = NO;
			barColour = TGColourFromHex(0x0E7ACD);
			barFrame = CGRectMake(15, 4, kPreviewBar, MAX(0, height - 11));
		}
		if (block.kind == TDPageBlockKindPageBlockList)
			inset += 20;

		CGFloat top = block.kind == TDPageBlockKindPageBlockSectionHeading ? 12 : 4;
		bodyHidden = NO;
		bodyFont = [TGInstantViewController fontForBlock:block];
		bodyTextColour = [TGInstantViewController colourForBlock:block];
		bodyText = block.kind == TDPageBlockKindPageBlockKicker ? text.uppercaseString : text;
		bodyBackgroundColour = block.kind == TDPageBlockKindPageBlockPreformatted
			? TGColourFromHex(0xEEF1F4)
			: [UIColor clearColor];
		bodyFrame = CGRectMake(inset, top, [TGInstantViewController textWidthForBlock:block width:width],
			MAX(0, height - 11 - (top - 4)));

		NSArray<TDTextEntity *> *entities = [TGInstantViewController styledEntitiesForBlock:block];
		if (entities.count) {
			TGRichTextPalette *palette = [TGRichTextPalette paletteWithFont:bodyFont
																	  colour:bodyTextColour
																  linkColour:TGColourFromHex(0x0E7ACD)
																accentColour:TGColourFromHex(0x0E7ACD)];
			NSAttributedString *styled = TGRichTextBuild(text, entities, palette, YES);
			bodyRichLayout = [TGRichTextLayout layoutWithText:styled
														  width:bodyFrame.size.width
													   maxLines:0
													  alignment:NSTextAlignmentLeft
												 expandedBlocks:nil emojiSource:[TGCustomEmojiImageSource new]
														 glyphs:TGEmojiSystemGlyphs()];
		}
	}

	return [[TGInstantViewItem alloc] initWithKind:kind
								   reuseIdentifier:reuseIdentifier
										 cellClass:cellClass
											height:height
										 barHidden:barHidden
										  barFrame:barFrame
										 barColour:barColour
									   photoFileId:photoFileId
									  pictureFrame:pictureFrame
								pictureEmptyColour:pictureEmptyColour
									 captionHidden:captionHidden
									   captionText:captionText
									  captionFrame:captionFrame
										bodyHidden:bodyHidden
										  bodyText:bodyText
										  bodyFont:bodyFont
									bodyTextColour:bodyTextColour
							  bodyBackgroundColour:bodyBackgroundColour
										 bodyFrame:bodyFrame
									bodyRichLayout:bodyRichLayout
							  cellBackgroundColour:cellBackgroundColour];
}

@end
