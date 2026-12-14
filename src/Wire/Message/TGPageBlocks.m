#import "TGPageBlocks.h"
#import "TGMessageModel.h"
#import "TDLib.h"
#import <objc/runtime.h>

NSString *const TGPageAnchorLinkScheme = @"tg-instant-view-anchor:";

static TDRichText *TGPageRichChild(TDRichText *node) {
	switch (node.kind) {
		case TDRichTextKindRichTextAnchorLink:
			return ((TDRichTextAnchorLink *)node).text;
		case TDRichTextKindRichTextBankCardNumber:
			return ((TDRichTextBankCardNumber *)node).text;
		case TDRichTextKindRichTextBold:
			return ((TDRichTextBold *)node).text;
		case TDRichTextKindRichTextBotCommand:
			return ((TDRichTextBotCommand *)node).text;
		case TDRichTextKindRichTextCashtag:
			return ((TDRichTextCashtag *)node).text;
		case TDRichTextKindRichTextDateTime:
			return ((TDRichTextDateTime *)node).text;
		case TDRichTextKindRichTextDiff:
			return ((TDRichTextDiff *)node).text;
		case TDRichTextKindRichTextEmailAddress:
			return ((TDRichTextEmailAddress *)node).text;
		case TDRichTextKindRichTextFixed:
			return ((TDRichTextFixed *)node).text;
		case TDRichTextKindRichTextHashtag:
			return ((TDRichTextHashtag *)node).text;
		case TDRichTextKindRichTextItalic:
			return ((TDRichTextItalic *)node).text;
		case TDRichTextKindRichTextMarked:
			return ((TDRichTextMarked *)node).text;
		case TDRichTextKindRichTextMention:
			return ((TDRichTextMention *)node).text;
		case TDRichTextKindRichTextMentionName:
			return ((TDRichTextMentionName *)node).text;
		case TDRichTextKindRichTextPhoneNumber:
			return ((TDRichTextPhoneNumber *)node).text;
		case TDRichTextKindRichTextReference:
			return ((TDRichTextReference *)node).text;
		case TDRichTextKindRichTextReferenceLink:
			return ((TDRichTextReferenceLink *)node).text;
		case TDRichTextKindRichTextSpoiler:
			return ((TDRichTextSpoiler *)node).text;
		case TDRichTextKindRichTextStrikethrough:
			return ((TDRichTextStrikethrough *)node).text;
		case TDRichTextKindRichTextSubscript:
			return ((TDRichTextSubscript *)node).text;
		case TDRichTextKindRichTextSuperscript:
			return ((TDRichTextSuperscript *)node).text;
		case TDRichTextKindRichTextUnderline:
			return ((TDRichTextUnderline *)node).text;
		case TDRichTextKindRichTextUrl:
			return ((TDRichTextUrl *)node).text;
		case TDRichTextKindRichTextTonAddress:
			return ((TDRichTextTonAddress *)node).text;
		case TDRichTextKindRichTextPlain:
		case TDRichTextKindRichTextCustomEmoji:
		case TDRichTextKindRichTextIcon:
		case TDRichTextKindRichTextMathematicalExpression:
		case TDRichTextKindRichTextButton:
		case TDRichTextKindRichTextAnchor:
		case TDRichTextKindRichTexts:
		case TDRichTextKindUnknown:
			return nil;
	}
}

static NSDictionary *TGPageRichLinkType(NSString *url) {
	if (!url.length)
		return nil;
	return TGTextEntityTypeJSON(@"textEntityTypeTextUrl", @{@"url" : url});
}

static NSDictionary *TGPageRichEntityType(TDRichText *node) {
	switch (node.kind) {
		case TDRichTextKindRichTextBold:
			return TGTextEntityTypeJSON(@"textEntityTypeBold", nil);
		case TDRichTextKindRichTextItalic:
			return TGTextEntityTypeJSON(@"textEntityTypeItalic", nil);
		case TDRichTextKindRichTextUnderline:
			return TGTextEntityTypeJSON(@"textEntityTypeUnderline", nil);
		case TDRichTextKindRichTextStrikethrough:
			return TGTextEntityTypeJSON(@"textEntityTypeStrikethrough", nil);
		case TDRichTextKindRichTextSpoiler:
			return TGTextEntityTypeJSON(@"textEntityTypeSpoiler", nil);
		case TDRichTextKindRichTextFixed:
			return TGTextEntityTypeJSON(@"textEntityTypeCode", nil);
		case TDRichTextKindRichTextUrl:
			return TGPageRichLinkType(((TDRichTextUrl *)node).url);
		case TDRichTextKindRichTextReferenceLink:
			return TGPageRichLinkType(((TDRichTextReferenceLink *)node).url);
		case TDRichTextKindRichTextAnchorLink: {
			TDRichTextAnchorLink *link = (TDRichTextAnchorLink *)node;
			if (link.anchorName.length)
				return TGPageRichLinkType([TGPageAnchorLinkScheme stringByAppendingString:link.anchorName]);
			return TGPageRichLinkType(link.url);
		}
		case TDRichTextKindRichTextEmailAddress:
			return TGTextEntityTypeJSON(@"textEntityTypeEmailAddress", nil);
		case TDRichTextKindRichTextPhoneNumber:
			return TGTextEntityTypeJSON(@"textEntityTypePhoneNumber", nil);
		case TDRichTextKindRichTextMention:
			return TGTextEntityTypeJSON(@"textEntityTypeMention", nil);
		case TDRichTextKindRichTextMentionName:
			return TGTextEntityTypeJSON(@"textEntityTypeMentionName",
				@{@"user_id" : @(((TDRichTextMentionName *)node).userId)});
		case TDRichTextKindRichTextHashtag:
			return TGTextEntityTypeJSON(@"textEntityTypeHashtag", nil);
		case TDRichTextKindRichTextCashtag:
			return TGTextEntityTypeJSON(@"textEntityTypeCashtag", nil);
		case TDRichTextKindRichTextBankCardNumber:
			return TGTextEntityTypeJSON(@"textEntityTypeBankCardNumber", nil);
		case TDRichTextKindRichTextBotCommand:
			return TGTextEntityTypeJSON(@"textEntityTypeBotCommand", nil);
		case TDRichTextKindRichTextPlain:
		case TDRichTextKindRichTextSubscript:
		case TDRichTextKindRichTextSuperscript:
		case TDRichTextKindRichTextMarked:
		case TDRichTextKindRichTextDateTime:
		case TDRichTextKindRichTextCustomEmoji:
		case TDRichTextKindRichTextIcon:
		case TDRichTextKindRichTextMathematicalExpression:
		case TDRichTextKindRichTextButton:
		case TDRichTextKindRichTextDiff:
		case TDRichTextKindRichTextTonAddress:
		case TDRichTextKindRichTextReference:
		case TDRichTextKindRichTextAnchor:
		case TDRichTextKindRichTexts:
		case TDRichTextKindUnknown:
			return nil;
	}
}

static void TGPageRichAppend(TDRichText *node, NSMutableString *text, NSMutableArray<TDTextEntity *> *entities);

static void TGPageRichAppendList(NSArray<TDRichText *> *nodes, NSMutableString *text, NSMutableArray<TDTextEntity *> *entities) {
	for (TDRichText *child in nodes)
		TGPageRichAppend(child, text, entities);
}

static void TGPageRichAppend(TDRichText *node, NSMutableString *text, NSMutableArray<TDTextEntity *> *entities) {
	if (!node)
		return;
	switch (node.kind) {
		case TDRichTextKindRichTextPlain: {
			NSString *plain = ((TDRichTextPlain *)node).text;
			if (plain)
				[text appendString:plain];
			return;
		}
		case TDRichTextKindRichTexts:
			TGPageRichAppendList(((TDRichTexts *)node).texts, text, entities);
			return;
		case TDRichTextKindRichTextAnchor:
		case TDRichTextKindRichTextIcon:
			return;
		case TDRichTextKindRichTextMathematicalExpression: {
			NSString *expression = ((TDRichTextMathematicalExpression *)node).expression;
			if (expression)
				[text appendString:expression];
			return;
		}
		case TDRichTextKindRichTextCustomEmoji: {
			NSString *alternative = ((TDRichTextCustomEmoji *)node).alternativeText;
			if (alternative)
				[text appendString:alternative];
			return;
		}
		case TDRichTextKindRichTextBold:
		case TDRichTextKindRichTextItalic:
		case TDRichTextKindRichTextUnderline:
		case TDRichTextKindRichTextStrikethrough:
		case TDRichTextKindRichTextSpoiler:
		case TDRichTextKindRichTextSubscript:
		case TDRichTextKindRichTextSuperscript:
		case TDRichTextKindRichTextMarked:
		case TDRichTextKindRichTextDateTime:
		case TDRichTextKindRichTextMention:
		case TDRichTextKindRichTextHashtag:
		case TDRichTextKindRichTextCashtag:
		case TDRichTextKindRichTextBankCardNumber:
		case TDRichTextKindRichTextBotCommand:
		case TDRichTextKindRichTextFixed:
		case TDRichTextKindRichTextMentionName:
		case TDRichTextKindRichTextUrl:
		case TDRichTextKindRichTextEmailAddress:
		case TDRichTextKindRichTextPhoneNumber:
		case TDRichTextKindRichTextButton:
		case TDRichTextKindRichTextDiff:
		case TDRichTextKindRichTextReference:
		case TDRichTextKindRichTextReferenceLink:
		case TDRichTextKindRichTextTonAddress:
		case TDRichTextKindRichTextAnchorLink:
		case TDRichTextKindUnknown:
			break;
	}

	NSInteger start = text.length;
	TGPageRichAppend(TGPageRichChild(node), text, entities);
	NSInteger length = text.length - start;
	NSDictionary *type = length > 0 ? TGPageRichEntityType(node) : nil;
	TDTextEntity *entity = type ? TGTypedEntityMake(start, length, type) : nil;
	if (entity)
		[entities addObject:entity];
}

NSString *TGPageRichText(TDRichText *node, NSArray<TDTextEntity *> *_Nullable *_Nullable entities) {
	NSMutableString *text = [NSMutableString string];
	NSMutableArray<TDTextEntity *> *out = [NSMutableArray array];
	TGPageRichAppend(node, text, out);
	if (entities)
		*entities = out;
	return text;
}

TDRichText *TGPageBlockText(TDPageBlock *block) {
	switch (block.kind) {
		case TDPageBlockKindPageBlockTitle:
			return ((TDPageBlockTitle *)block).title;
		case TDPageBlockKindPageBlockSubtitle:
			return ((TDPageBlockSubtitle *)block).subtitle;
		case TDPageBlockKindPageBlockHeader:
			return ((TDPageBlockHeader *)block).header;
		case TDPageBlockKindPageBlockSubheader:
			return ((TDPageBlockSubheader *)block).subheader;
		case TDPageBlockKindPageBlockKicker:
			return ((TDPageBlockKicker *)block).kicker;
		case TDPageBlockKindPageBlockFooter:
			return ((TDPageBlockFooter *)block).footer;
		case TDPageBlockKindPageBlockAuthorDate:
			return ((TDPageBlockAuthorDate *)block).author;
		case TDPageBlockKindPageBlockParagraph:
			return ((TDPageBlockParagraph *)block).text;
		case TDPageBlockKindPageBlockPullQuote:
			return ((TDPageBlockPullQuote *)block).text;
		case TDPageBlockKindPageBlockPreformatted:
			return ((TDPageBlockPreformatted *)block).text;
		case TDPageBlockKindPageBlockSectionHeading:
			return ((TDPageBlockSectionHeading *)block).text;
		case TDPageBlockKindPageBlockThinking:
			return ((TDPageBlockThinking *)block).text;
		case TDPageBlockKindPageBlockDetails:
			return ((TDPageBlockDetails *)block).header;
		case TDPageBlockKindPageBlockRelatedArticles:
			return ((TDPageBlockRelatedArticles *)block).header;
		case TDPageBlockKindPageBlockDivider:
		case TDPageBlockKindPageBlockMathematicalExpression:
		case TDPageBlockKindPageBlockAnchor:
		case TDPageBlockKindPageBlockList:
		case TDPageBlockKindPageBlockBlockQuote:
		case TDPageBlockKindPageBlockExpandableBlockQuote:
		case TDPageBlockKindPageBlockAnimation:
		case TDPageBlockKindPageBlockAudio:
		case TDPageBlockKindPageBlockDocument:
		case TDPageBlockKindPageBlockPhoto:
		case TDPageBlockKindPageBlockVideo:
		case TDPageBlockKindPageBlockVoiceNote:
		case TDPageBlockKindPageBlockCover:
		case TDPageBlockKindPageBlockEmbedded:
		case TDPageBlockKindPageBlockEmbeddedPost:
		case TDPageBlockKindPageBlockCollage:
		case TDPageBlockKindPageBlockSlideshow:
		case TDPageBlockKindPageBlockChatLink:
		case TDPageBlockKindPageBlockTable:
		case TDPageBlockKindPageBlockMap:
		case TDPageBlockKindPageBlockButtonRow:
		case TDPageBlockKindPageBlockUnsupported:
		case TDPageBlockKindUnknown:
			return nil;
	}
}

static NSArray<TDPageBlock *> *TGPageNestedBlocks(TDPageBlock *block) {
	switch (block.kind) {
		case TDPageBlockKindPageBlockCover: {
			TDPageBlock *cover = ((TDPageBlockCover *)block).cover;
			return cover ? @[ cover ] : @[];
		}
		case TDPageBlockKindPageBlockEmbeddedPost:
			return ((TDPageBlockEmbeddedPost *)block).blocks;
		case TDPageBlockKindPageBlockCollage:
			return ((TDPageBlockCollage *)block).blocks;
		case TDPageBlockKindPageBlockSlideshow:
			return ((TDPageBlockSlideshow *)block).blocks;
		case TDPageBlockKindPageBlockBlockQuote:
			return ((TDPageBlockBlockQuote *)block).blocks;
		case TDPageBlockKindPageBlockExpandableBlockQuote:
			return ((TDPageBlockExpandableBlockQuote *)block).blocks;
		case TDPageBlockKindPageBlockDetails:
			return ((TDPageBlockDetails *)block).blocks;
		case TDPageBlockKindPageBlockTitle:
		case TDPageBlockKindPageBlockSubtitle:
		case TDPageBlockKindPageBlockAuthorDate:
		case TDPageBlockKindPageBlockHeader:
		case TDPageBlockKindPageBlockSubheader:
		case TDPageBlockKindPageBlockSectionHeading:
		case TDPageBlockKindPageBlockKicker:
		case TDPageBlockKindPageBlockParagraph:
		case TDPageBlockKindPageBlockPreformatted:
		case TDPageBlockKindPageBlockFooter:
		case TDPageBlockKindPageBlockThinking:
		case TDPageBlockKindPageBlockDivider:
		case TDPageBlockKindPageBlockMathematicalExpression:
		case TDPageBlockKindPageBlockAnchor:
		case TDPageBlockKindPageBlockList:
		case TDPageBlockKindPageBlockPullQuote:
		case TDPageBlockKindPageBlockAnimation:
		case TDPageBlockKindPageBlockAudio:
		case TDPageBlockKindPageBlockDocument:
		case TDPageBlockKindPageBlockPhoto:
		case TDPageBlockKindPageBlockVideo:
		case TDPageBlockKindPageBlockVoiceNote:
		case TDPageBlockKindPageBlockEmbedded:
		case TDPageBlockKindPageBlockChatLink:
		case TDPageBlockKindPageBlockTable:
		case TDPageBlockKindPageBlockRelatedArticles:
		case TDPageBlockKindPageBlockMap:
		case TDPageBlockKindPageBlockButtonRow:
		case TDPageBlockKindPageBlockUnsupported:
		case TDPageBlockKindUnknown:
			return @[];
	}
}

NSString *TGPageBlockPlainText(TDPageBlock *block) {
	NSString *text = TGPageRichText(TGPageBlockText(block), nil);
	if (text.length)
		return text;
	NSMutableString *joined = [NSMutableString string];
	for (TDPageBlock *inner in TGPageNestedBlocks(block)) {
		NSString *innerText = TGPageBlockPlainText(inner);
		if (innerText.length) {
			if (joined.length)
				[joined appendString:@" "];
			[joined appendString:innerText];
		}
	}
	return joined;
}

TDPageBlock *TGPageBlockMedia(TDPageBlock *block) {
	if (block.kind == TDPageBlockKindPageBlockCover)
		return ((TDPageBlockCover *)block).cover;
	return block;
}

TDRichText *TGPageMediaCaptionText(TDPageBlock *block) {
	TDPageBlock *media = TGPageBlockMedia(block);
	TDPageBlockCaption *caption = nil;
	switch (media.kind) {
		case TDPageBlockKindPageBlockPhoto:
			caption = ((TDPageBlockPhoto *)media).caption;
			break;
		case TDPageBlockKindPageBlockAnimation:
			caption = ((TDPageBlockAnimation *)media).caption;
			break;
		case TDPageBlockKindPageBlockVideo:
			caption = ((TDPageBlockVideo *)media).caption;
			break;
		case TDPageBlockKindPageBlockTitle:
		case TDPageBlockKindPageBlockSubtitle:
		case TDPageBlockKindPageBlockAuthorDate:
		case TDPageBlockKindPageBlockHeader:
		case TDPageBlockKindPageBlockSubheader:
		case TDPageBlockKindPageBlockSectionHeading:
		case TDPageBlockKindPageBlockKicker:
		case TDPageBlockKindPageBlockParagraph:
		case TDPageBlockKindPageBlockPreformatted:
		case TDPageBlockKindPageBlockFooter:
		case TDPageBlockKindPageBlockThinking:
		case TDPageBlockKindPageBlockDivider:
		case TDPageBlockKindPageBlockMathematicalExpression:
		case TDPageBlockKindPageBlockAnchor:
		case TDPageBlockKindPageBlockList:
		case TDPageBlockKindPageBlockBlockQuote:
		case TDPageBlockKindPageBlockExpandableBlockQuote:
		case TDPageBlockKindPageBlockPullQuote:
		case TDPageBlockKindPageBlockAudio:
		case TDPageBlockKindPageBlockDocument:
		case TDPageBlockKindPageBlockVoiceNote:
		case TDPageBlockKindPageBlockCover:
		case TDPageBlockKindPageBlockEmbedded:
		case TDPageBlockKindPageBlockEmbeddedPost:
		case TDPageBlockKindPageBlockCollage:
		case TDPageBlockKindPageBlockSlideshow:
		case TDPageBlockKindPageBlockChatLink:
		case TDPageBlockKindPageBlockTable:
		case TDPageBlockKindPageBlockDetails:
		case TDPageBlockKindPageBlockRelatedArticles:
		case TDPageBlockKindPageBlockMap:
		case TDPageBlockKindPageBlockButtonRow:
		case TDPageBlockKindPageBlockUnsupported:
		case TDPageBlockKindUnknown:
			break;
	}
	return caption.text;
}

NSString *TGPageBlockURL(TDPageBlock *block) {
	TDPageBlock *media = TGPageBlockMedia(block);
	NSString *url = nil;
	switch (media.kind) {
		case TDPageBlockKindPageBlockPhoto:
			url = ((TDPageBlockPhoto *)media).url;
			break;
		case TDPageBlockKindPageBlockEmbedded:
			url = ((TDPageBlockEmbedded *)media).url;
			break;
		case TDPageBlockKindPageBlockEmbeddedPost:
			url = ((TDPageBlockEmbeddedPost *)media).url;
			break;
		case TDPageBlockKindPageBlockTitle:
		case TDPageBlockKindPageBlockSubtitle:
		case TDPageBlockKindPageBlockAuthorDate:
		case TDPageBlockKindPageBlockHeader:
		case TDPageBlockKindPageBlockSubheader:
		case TDPageBlockKindPageBlockSectionHeading:
		case TDPageBlockKindPageBlockKicker:
		case TDPageBlockKindPageBlockParagraph:
		case TDPageBlockKindPageBlockPreformatted:
		case TDPageBlockKindPageBlockFooter:
		case TDPageBlockKindPageBlockThinking:
		case TDPageBlockKindPageBlockDivider:
		case TDPageBlockKindPageBlockMathematicalExpression:
		case TDPageBlockKindPageBlockAnchor:
		case TDPageBlockKindPageBlockList:
		case TDPageBlockKindPageBlockBlockQuote:
		case TDPageBlockKindPageBlockExpandableBlockQuote:
		case TDPageBlockKindPageBlockPullQuote:
		case TDPageBlockKindPageBlockAnimation:
		case TDPageBlockKindPageBlockAudio:
		case TDPageBlockKindPageBlockDocument:
		case TDPageBlockKindPageBlockVideo:
		case TDPageBlockKindPageBlockVoiceNote:
		case TDPageBlockKindPageBlockCover:
		case TDPageBlockKindPageBlockCollage:
		case TDPageBlockKindPageBlockSlideshow:
		case TDPageBlockKindPageBlockChatLink:
		case TDPageBlockKindPageBlockTable:
		case TDPageBlockKindPageBlockDetails:
		case TDPageBlockKindPageBlockRelatedArticles:
		case TDPageBlockKindPageBlockMap:
		case TDPageBlockKindPageBlockButtonRow:
		case TDPageBlockKindPageBlockUnsupported:
		case TDPageBlockKindUnknown:
			break;
	}
	return url.length ? url : nil;
}

TDPhotoSize *TGPageBiggestPhotoSize(TDPhoto *photo) {
	TDPhotoSize *best = nil;
	int64_t bestArea = -1;
	for (TDPhotoSize *size in photo.sizes) {
		int64_t area = (int64_t)size.width * (int64_t)size.height;
		if (area > bestArea) {
			bestArea = area;
			best = size;
		}
	}
	return best;
}

static NSNumber *TGPageFileNumber(TDFile *file) {
	return file ? @(file.identifier) : nil;
}

NSNumber *TGPageMediaFileId(TDPageBlock *block) {
	TDPageBlock *media = TGPageBlockMedia(block);
	switch (media.kind) {
		case TDPageBlockKindPageBlockPhoto:
			return TGPageFileNumber(TGPageBiggestPhotoSize(((TDPageBlockPhoto *)media).photo).photo);
		case TDPageBlockKindPageBlockAnimation:
			return TGPageFileNumber(((TDPageBlockAnimation *)media).animation.thumbnail.file);
		case TDPageBlockKindPageBlockVideo:
			return TGPageFileNumber(((TDPageBlockVideo *)media).video.thumbnail.file);
		case TDPageBlockKindPageBlockTitle:
		case TDPageBlockKindPageBlockSubtitle:
		case TDPageBlockKindPageBlockAuthorDate:
		case TDPageBlockKindPageBlockHeader:
		case TDPageBlockKindPageBlockSubheader:
		case TDPageBlockKindPageBlockSectionHeading:
		case TDPageBlockKindPageBlockKicker:
		case TDPageBlockKindPageBlockParagraph:
		case TDPageBlockKindPageBlockPreformatted:
		case TDPageBlockKindPageBlockFooter:
		case TDPageBlockKindPageBlockThinking:
		case TDPageBlockKindPageBlockDivider:
		case TDPageBlockKindPageBlockMathematicalExpression:
		case TDPageBlockKindPageBlockAnchor:
		case TDPageBlockKindPageBlockList:
		case TDPageBlockKindPageBlockBlockQuote:
		case TDPageBlockKindPageBlockExpandableBlockQuote:
		case TDPageBlockKindPageBlockPullQuote:
		case TDPageBlockKindPageBlockAudio:
		case TDPageBlockKindPageBlockDocument:
		case TDPageBlockKindPageBlockVoiceNote:
		case TDPageBlockKindPageBlockCover:
		case TDPageBlockKindPageBlockEmbedded:
		case TDPageBlockKindPageBlockEmbeddedPost:
		case TDPageBlockKindPageBlockCollage:
		case TDPageBlockKindPageBlockSlideshow:
		case TDPageBlockKindPageBlockChatLink:
		case TDPageBlockKindPageBlockTable:
		case TDPageBlockKindPageBlockDetails:
		case TDPageBlockKindPageBlockRelatedArticles:
		case TDPageBlockKindPageBlockMap:
		case TDPageBlockKindPageBlockButtonRow:
		case TDPageBlockKindPageBlockUnsupported:
		case TDPageBlockKindUnknown:
			return nil;
	}
}

typedef struct {
	NSInteger width;
	NSInteger height;
} TGPageMediaDimensions;

static void TGPageMediaSizeCompute(TDPageBlock *block, NSInteger *width, NSInteger *height) {
	TDPageBlock *media = TGPageBlockMedia(block);
	switch (media.kind) {
		case TDPageBlockKindPageBlockPhoto: {
			TDPhotoSize *size = TGPageBiggestPhotoSize(((TDPageBlockPhoto *)media).photo);
			*width = size.width;
			*height = size.height;
			return;
		}
		case TDPageBlockKindPageBlockAnimation:
			*width = ((TDPageBlockAnimation *)media).animation.width;
			*height = ((TDPageBlockAnimation *)media).animation.height;
			return;
		case TDPageBlockKindPageBlockVideo:
			*width = ((TDPageBlockVideo *)media).video.width;
			*height = ((TDPageBlockVideo *)media).video.height;
			return;
		case TDPageBlockKindPageBlockTitle:
		case TDPageBlockKindPageBlockSubtitle:
		case TDPageBlockKindPageBlockAuthorDate:
		case TDPageBlockKindPageBlockHeader:
		case TDPageBlockKindPageBlockSubheader:
		case TDPageBlockKindPageBlockSectionHeading:
		case TDPageBlockKindPageBlockKicker:
		case TDPageBlockKindPageBlockParagraph:
		case TDPageBlockKindPageBlockPreformatted:
		case TDPageBlockKindPageBlockFooter:
		case TDPageBlockKindPageBlockThinking:
		case TDPageBlockKindPageBlockDivider:
		case TDPageBlockKindPageBlockMathematicalExpression:
		case TDPageBlockKindPageBlockAnchor:
		case TDPageBlockKindPageBlockList:
		case TDPageBlockKindPageBlockBlockQuote:
		case TDPageBlockKindPageBlockExpandableBlockQuote:
		case TDPageBlockKindPageBlockPullQuote:
		case TDPageBlockKindPageBlockAudio:
		case TDPageBlockKindPageBlockDocument:
		case TDPageBlockKindPageBlockVoiceNote:
		case TDPageBlockKindPageBlockCover:
		case TDPageBlockKindPageBlockEmbedded:
		case TDPageBlockKindPageBlockEmbeddedPost:
		case TDPageBlockKindPageBlockCollage:
		case TDPageBlockKindPageBlockSlideshow:
		case TDPageBlockKindPageBlockChatLink:
		case TDPageBlockKindPageBlockTable:
		case TDPageBlockKindPageBlockDetails:
		case TDPageBlockKindPageBlockRelatedArticles:
		case TDPageBlockKindPageBlockMap:
		case TDPageBlockKindPageBlockButtonRow:
		case TDPageBlockKindPageBlockUnsupported:
		case TDPageBlockKindUnknown:
			*width = 0;
			*height = 0;
			return;
	}
}

void TGPageMediaSize(TDPageBlock *block, NSInteger *width, NSInteger *height) {
	if (!block) {
		TGPageMediaSizeCompute(block, width, height);
		return;
	}

	static char cacheKey;
	NSValue *cached = objc_getAssociatedObject(block, &cacheKey);
	if (cached) {
		TGPageMediaDimensions dimensions;
		[cached getValue:&dimensions];
		*width = dimensions.width;
		*height = dimensions.height;
		return;
	}

	NSInteger computedWidth = 0;
	NSInteger computedHeight = 0;
	TGPageMediaSizeCompute(block, &computedWidth, &computedHeight);
	TGPageMediaDimensions dimensions = { computedWidth, computedHeight };
	objc_setAssociatedObject(block, &cacheKey,
		[NSValue valueWithBytes:&dimensions objCType:@encode(TGPageMediaDimensions)],
		OBJC_ASSOCIATION_RETAIN_NONATOMIC);
	*width = computedWidth;
	*height = computedHeight;
}
