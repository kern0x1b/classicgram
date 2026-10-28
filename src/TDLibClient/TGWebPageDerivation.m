#import "TGWebPageDerivation.h"
#import "TGStringTruncation.h"
#import "TDFile.h"
#import "TDPhoto.h"
#import "TDPhotoSize.h"
#import "TDThumbnail.h"
#import "TDAnimation.h"
#import "TDVideo.h"
#import "TDAudio.h"
#import "TDVoiceNote.h"
#import "TDLocation.h"
#import "TDChatPhotoInfo.h"
#import "TDPageBlock.h"
#import "TDPageBlockAnchor.h"
#import "TDPageBlockAudio.h"
#import "TDPageBlockAnimation.h"
#import "TDPageBlockAuthorDate.h"
#import "TDPageBlockBlockQuote.h"
#import "TDPageBlockCaption.h"
#import "TDPageBlockChatLink.h"
#import "TDPageBlockCollage.h"
#import "TDPageBlockCover.h"
#import "TDPageBlockDetails.h"
#import "TDPageBlockEmbedded.h"
#import "TDPageBlockEmbeddedPost.h"
#import "TDPageBlockExpandableBlockQuote.h"
#import "TDPageBlockFooter.h"
#import "TDPageBlockHeader.h"
#import "TDPageBlockKicker.h"
#import "TDPageBlockList.h"
#import "TDPageBlockListItem.h"
#import "TDPageBlockMap.h"
#import "TDPageBlockParagraph.h"
#import "TDPageBlockPhoto.h"
#import "TDPageBlockPreformatted.h"
#import "TDPageBlockPullQuote.h"
#import "TDPageBlockRelatedArticle.h"
#import "TDPageBlockRelatedArticles.h"
#import "TDPageBlockSectionHeading.h"
#import "TDPageBlockSlideshow.h"
#import "TDPageBlockSubheader.h"
#import "TDPageBlockSubtitle.h"
#import "TDPageBlockTable.h"
#import "TDPageBlockTableCell.h"
#import "TDPageBlockThinking.h"
#import "TDPageBlockTitle.h"
#import "TDPageBlockVideo.h"
#import "TDPageBlockVoiceNote.h"
#import "TDPageBlockDocument.h"
#import "TDPageBlockHorizontalAlignment.h"
#import "TDPageBlockVerticalAlignment.h"
#import "TDRichText.h"
#import "TDRichTextAnchorLink.h"
#import "TDRichTextBankCardNumber.h"
#import "TDRichTextBold.h"
#import "TDRichTextBotCommand.h"
#import "TDRichTextCashtag.h"
#import "TDRichTextCustomEmoji.h"
#import "TDRichTextDateTime.h"
#import "TDRichTextDiff.h"
#import "TDRichTextEmailAddress.h"
#import "TDRichTextFixed.h"
#import "TDRichTextHashtag.h"
#import "TDRichTextItalic.h"
#import "TDRichTextMarked.h"
#import "TDRichTextMathematicalExpression.h"
#import "TDRichTextMention.h"
#import "TDRichTextMentionName.h"
#import "TDRichTextPhoneNumber.h"
#import "TDRichTextPlain.h"
#import "TDRichTextReference.h"
#import "TDRichTextReferenceLink.h"
#import "TDRichTextSpoiler.h"
#import "TDRichTextStrikethrough.h"
#import "TDRichTextSubscript.h"
#import "TDRichTextSuperscript.h"
#import "TDRichTextUnderline.h"
#import "TDRichTextUrl.h"
#import "TDRichTexts.h"
#import "TDWebPageInstantView.h"

NSString *TGWebPageKindName(NSString *typeName, NSString *prefix) {
	NSString *name = typeName;
	if (prefix.length && name.length > prefix.length && [name hasPrefix:prefix])
		name = [name substringFromIndex:prefix.length];
	if (name.length == 0)
		return nil;
	return TGStringWithFirstCharacterLowercased(name);
}

void TGWebPageSetString(NSMutableDictionary *out, NSString *key, NSString *value) {
	if (value.length)
		out[key] = value;
}

NSNumber *TGWebPageFileId(TDFile *file) {
	if (!file)
		return nil;
	return @(file.identifier);
}

static TDPhotoSize *TGWebPageBiggestSize(TDPhoto *photo) {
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

void TGWebPageAddPhoto(NSMutableDictionary *out, TDPhoto *photo) {
	TDPhotoSize *size = TGWebPageBiggestSize(photo);
	NSNumber *fileId = TGWebPageFileId(size.photo);
	if (!fileId)
		return;
	out[@"photoFileId"] = fileId;
	out[@"width"] = @(size.width);
	out[@"height"] = @(size.height);
}

void TGWebPageAddThumbnail(NSMutableDictionary *out, TDThumbnail *thumbnail) {
	NSNumber *fileId = TGWebPageFileId(thumbnail.file);
	if (!fileId)
		return;
	out[@"photoFileId"] = fileId;
	if (!out[@"width"]) {
		out[@"width"] = @(thumbnail.width);
		out[@"height"] = @(thumbnail.height);
	}
}

static TDRichText *TGWebPageRichChild(TDRichText *node) {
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
		default:
			return nil;
	}
}

static void TGWebPageRunFields(NSMutableDictionary *run, TDRichText *node) {
	switch (node.kind) {
		case TDRichTextKindRichTextUrl:
			TGWebPageSetString(run, @"url", ((TDRichTextUrl *)node).url);
			run[@"tappable"] = @YES;
			return;
		case TDRichTextKindRichTextReferenceLink:
			TGWebPageSetString(run, @"url", ((TDRichTextReferenceLink *)node).url);
			run[@"tappable"] = @YES;
			return;
		case TDRichTextKindRichTextEmailAddress:
			TGWebPageSetString(run, @"email", ((TDRichTextEmailAddress *)node).emailAddress);
			run[@"tappable"] = @YES;
			return;
		case TDRichTextKindRichTextPhoneNumber:
			TGWebPageSetString(run, @"phone", ((TDRichTextPhoneNumber *)node).phoneNumber);
			run[@"tappable"] = @YES;
			return;
		case TDRichTextKindRichTextAnchorLink:
			TGWebPageSetString(run, @"anchor", ((TDRichTextAnchorLink *)node).anchorName);
			TGWebPageSetString(run, @"url", ((TDRichTextAnchorLink *)node).url);
			run[@"tappable"] = @YES;
			return;
		case TDRichTextKindRichTextMention:
			TGWebPageSetString(run, @"username", ((TDRichTextMention *)node).username);
			run[@"tappable"] = @YES;
			return;
		case TDRichTextKindRichTextHashtag:
			TGWebPageSetString(run, @"hashtag", ((TDRichTextHashtag *)node).hashtag);
			run[@"tappable"] = @YES;
			return;
		case TDRichTextKindRichTextCashtag:
			TGWebPageSetString(run, @"cashtag", ((TDRichTextCashtag *)node).cashtag);
			run[@"tappable"] = @YES;
			return;
		case TDRichTextKindRichTextBankCardNumber:
			TGWebPageSetString(run, @"bankCard", ((TDRichTextBankCardNumber *)node).bankCardNumber);
			run[@"tappable"] = @YES;
			return;
		case TDRichTextKindRichTextMentionName:
			run[@"userId"] = @(((TDRichTextMentionName *)node).userId);
			run[@"tappable"] = @YES;
			return;
		default:
			return;
	}
}

static void TGWebPageAppendRich(TDRichText *node, NSMutableString *text, NSMutableArray *runs);

static void TGWebPageAppendRichList(NSArray<TDRichText *> *nodes, NSMutableString *text, NSMutableArray *runs) {
	for (TDRichText *child in nodes)
		TGWebPageAppendRich(child, text, runs);
}

static void TGWebPageAppendRich(TDRichText *node, NSMutableString *text, NSMutableArray *runs) {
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
			TGWebPageAppendRichList(((TDRichTexts *)node).texts, text, runs);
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
		default:
			break;
	}

	NSInteger start = text.length;
	TGWebPageAppendRich(TGWebPageRichChild(node), text, runs);
	NSInteger length = text.length - start;
	if (length == 0)
		return;

	NSMutableDictionary *run = [NSMutableDictionary dictionary];
	run[@"offset"] = @(start);
	run[@"length"] = @(length);
	run[@"kind"] = TGWebPageKindName(node.typeName, @"richText");
	run[@"tappable"] = @NO;
	TGWebPageRunFields(run, node);
	[runs addObject:run];
}

NSDictionary *TGWebPageRichPair(TDRichText *node, NSString *textKey, NSString *runsKey) {
	NSMutableString *text = [NSMutableString string];
	NSMutableArray *runs = [NSMutableArray array];
	TGWebPageAppendRich(node, text, runs);
	if (text.length == 0 && runs.count == 0)
		return nil;
	return @{textKey : [NSString stringWithString:text], runsKey : runs};
}

static void TGWebPageMergeRich(NSMutableDictionary *out, TDRichText *node, NSString *textKey, NSString *runsKey) {
	NSDictionary *pair = TGWebPageRichPair(node, textKey, runsKey);
	if (pair)
		[out addEntriesFromDictionary:pair];
}

static void TGWebPageMergeCaption(NSMutableDictionary *out, TDPageBlockCaption *caption) {
	if (!caption)
		return;
	TGWebPageMergeRich(out, caption.text, @"captionText", @"captionRuns");
	TGWebPageMergeRich(out, caption.credit, @"creditText", @"creditRuns");
}

static void TGWebPageMergeBlockRich(NSMutableDictionary *out, TDPageBlock *block) {
	switch (block.kind) {
		case TDPageBlockKindPageBlockTitle:
			TGWebPageMergeRich(out, ((TDPageBlockTitle *)block).title, @"text", @"runs");
			return;
		case TDPageBlockKindPageBlockSubtitle:
			TGWebPageMergeRich(out, ((TDPageBlockSubtitle *)block).subtitle, @"text", @"runs");
			return;
		case TDPageBlockKindPageBlockHeader:
			TGWebPageMergeRich(out, ((TDPageBlockHeader *)block).header, @"text", @"runs");
			return;
		case TDPageBlockKindPageBlockSubheader:
			TGWebPageMergeRich(out, ((TDPageBlockSubheader *)block).subheader, @"text", @"runs");
			return;
		case TDPageBlockKindPageBlockKicker:
			TGWebPageMergeRich(out, ((TDPageBlockKicker *)block).kicker, @"text", @"runs");
			return;
		case TDPageBlockKindPageBlockFooter:
			TGWebPageMergeRich(out, ((TDPageBlockFooter *)block).footer, @"text", @"runs");
			return;
		case TDPageBlockKindPageBlockAuthorDate:
			TGWebPageMergeRich(out, ((TDPageBlockAuthorDate *)block).author, @"text", @"runs");
			return;
		case TDPageBlockKindPageBlockParagraph:
			TGWebPageMergeRich(out, ((TDPageBlockParagraph *)block).text, @"text", @"runs");
			return;
		case TDPageBlockKindPageBlockPullQuote:
			TGWebPageMergeRich(out, ((TDPageBlockPullQuote *)block).text, @"text", @"runs");
			TGWebPageMergeRich(out, ((TDPageBlockPullQuote *)block).credit, @"creditText", @"creditRuns");
			return;
		case TDPageBlockKindPageBlockPreformatted:
			TGWebPageMergeRich(out, ((TDPageBlockPreformatted *)block).text, @"text", @"runs");
			return;
		case TDPageBlockKindPageBlockSectionHeading:
			TGWebPageMergeRich(out, ((TDPageBlockSectionHeading *)block).text, @"text", @"runs");
			return;
		case TDPageBlockKindPageBlockExpandableBlockQuote:
			TGWebPageMergeRich(out, ((TDPageBlockExpandableBlockQuote *)block).text, @"text", @"runs");
			TGWebPageMergeRich(out, ((TDPageBlockExpandableBlockQuote *)block).credit, @"creditText", @"creditRuns");
			return;
		case TDPageBlockKindPageBlockThinking:
			TGWebPageMergeRich(out, ((TDPageBlockThinking *)block).text, @"text", @"runs");
			return;
		case TDPageBlockKindPageBlockBlockQuote:
			TGWebPageMergeRich(out, ((TDPageBlockBlockQuote *)block).credit, @"creditText", @"creditRuns");
			return;
		case TDPageBlockKindPageBlockDetails:
			TGWebPageMergeRich(out, ((TDPageBlockDetails *)block).header, @"text", @"runs");
			return;
		case TDPageBlockKindPageBlockRelatedArticles:
			TGWebPageMergeRich(out, ((TDPageBlockRelatedArticles *)block).header, @"text", @"runs");
			return;
		default:
			return;
	}
}

static NSDictionary *TGWebPageBlock(TDPageBlock *block);

NSArray *TGWebPageBlocks(NSArray<TDPageBlock *> *blocks) {
	NSMutableArray *out = [NSMutableArray array];
	for (TDPageBlock *raw in blocks) {
		NSDictionary *block = TGWebPageBlock(raw);
		if (block)
			[out addObject:block];
	}
	return out;
}

static NSDictionary *TGWebPageBlock(TDPageBlock *block) {
	if (!block)
		return nil;
	NSString *kind = TGWebPageKindName(block.typeName, @"pageBlock");
	if (!kind)
		return nil;
	NSMutableDictionary *out = [NSMutableDictionary dictionary];
	out[@"kind"] = kind;
	TGWebPageMergeBlockRich(out, block);

	switch (block.kind) {
		case TDPageBlockKindPageBlockAuthorDate:
			out[@"publishDate"] = @(((TDPageBlockAuthorDate *)block).publishDate);
			break;
		case TDPageBlockKindPageBlockPreformatted:
			TGWebPageSetString(out, @"language", ((TDPageBlockPreformatted *)block).language);
			break;
		case TDPageBlockKindPageBlockSectionHeading:
			out[@"size"] = @(((TDPageBlockSectionHeading *)block).size);
			break;
		case TDPageBlockKindPageBlockAnchor:
			TGWebPageSetString(out, @"name", ((TDPageBlockAnchor *)block).name);
			break;
		case TDPageBlockKindPageBlockPhoto: {
			TDPageBlockPhoto *photo = (TDPageBlockPhoto *)block;
			TGWebPageMergeCaption(out, photo.caption);
			TGWebPageAddPhoto(out, photo.photo);
			TGWebPageSetString(out, @"url", photo.url);
			break;
		}
		case TDPageBlockKindPageBlockAnimation: {
			TDPageBlockAnimation *animationBlock = (TDPageBlockAnimation *)block;
			TGWebPageMergeCaption(out, animationBlock.caption);
			TDAnimation *media = animationBlock.animation;
			NSNumber *fileId = TGWebPageFileId(media.animation);
			if (fileId)
				out[@"fileId"] = fileId;
			if (media) {
				out[@"width"] = @(media.width);
				out[@"height"] = @(media.height);
				out[@"duration"] = @(media.duration);
				TGWebPageAddThumbnail(out, media.thumbnail);
			}
			out[@"autoplay"] = @(animationBlock.needAutoplay);
			break;
		}
		case TDPageBlockKindPageBlockVideo: {
			TDPageBlockVideo *videoBlock = (TDPageBlockVideo *)block;
			TGWebPageMergeCaption(out, videoBlock.caption);
			TDVideo *media = videoBlock.video;
			NSNumber *fileId = TGWebPageFileId(media.video);
			if (fileId)
				out[@"fileId"] = fileId;
			if (media) {
				out[@"width"] = @(media.width);
				out[@"height"] = @(media.height);
				out[@"duration"] = @(media.duration);
				TGWebPageAddThumbnail(out, media.thumbnail);
			}
			out[@"autoplay"] = @(videoBlock.needAutoplay);
			out[@"looped"] = @(videoBlock.isLooped);
			break;
		}
		case TDPageBlockKindPageBlockAudio: {
			TDPageBlockAudio *audioBlock = (TDPageBlockAudio *)block;
			TGWebPageMergeCaption(out, audioBlock.caption);
			TDAudio *media = audioBlock.audio;
			NSNumber *fileId = TGWebPageFileId(media.audio);
			if (fileId)
				out[@"fileId"] = fileId;
			if (media) {
				out[@"duration"] = @(media.duration);
				TGWebPageSetString(out, @"performer", media.performer);
				TGWebPageSetString(out, @"trackName", media.title);
			}
			break;
		}
		case TDPageBlockKindPageBlockVoiceNote: {
			TDPageBlockVoiceNote *voiceBlock = (TDPageBlockVoiceNote *)block;
			TGWebPageMergeCaption(out, voiceBlock.caption);
			TDVoiceNote *media = voiceBlock.voiceNote;
			NSNumber *fileId = TGWebPageFileId(media.voice);
			if (fileId)
				out[@"fileId"] = fileId;
			if (media)
				out[@"duration"] = @(media.duration);
			break;
		}
		case TDPageBlockKindPageBlockCover: {
			NSDictionary *cover = TGWebPageBlock(((TDPageBlockCover *)block).cover);
			if (cover) {
				out[@"blocks"] = @[ cover ];
				NSMutableDictionary *hoisted = [cover mutableCopy];
				[hoisted removeObjectForKey:@"kind"];
				[out addEntriesFromDictionary:hoisted];
			}
			break;
		}
		case TDPageBlockKindPageBlockEmbedded: {
			TDPageBlockEmbedded *embedded = (TDPageBlockEmbedded *)block;
			TGWebPageMergeCaption(out, embedded.caption);
			TGWebPageSetString(out, @"url", embedded.url);
			TGWebPageAddPhoto(out, embedded.posterPhoto);
			out[@"width"] = @(embedded.width);
			out[@"height"] = @(embedded.height);
			break;
		}
		case TDPageBlockKindPageBlockEmbeddedPost: {
			TDPageBlockEmbeddedPost *post = (TDPageBlockEmbeddedPost *)block;
			TGWebPageMergeCaption(out, post.caption);
			TGWebPageSetString(out, @"url", post.url);
			TGWebPageSetString(out, @"author", post.author);
			out[@"publishDate"] = @(post.date);
			TGWebPageAddPhoto(out, post.authorPhoto);
			out[@"blocks"] = TGWebPageBlocks(post.blocks);
			break;
		}
		case TDPageBlockKindPageBlockCollage: {
			TDPageBlockCollage *collage = (TDPageBlockCollage *)block;
			TGWebPageMergeCaption(out, collage.caption);
			out[@"blocks"] = TGWebPageBlocks(collage.blocks);
			break;
		}
		case TDPageBlockKindPageBlockSlideshow: {
			TDPageBlockSlideshow *slideshow = (TDPageBlockSlideshow *)block;
			TGWebPageMergeCaption(out, slideshow.caption);
			out[@"blocks"] = TGWebPageBlocks(slideshow.blocks);
			break;
		}
		case TDPageBlockKindPageBlockBlockQuote:
			out[@"blocks"] = TGWebPageBlocks(((TDPageBlockBlockQuote *)block).blocks);
			break;
		case TDPageBlockKindPageBlockDetails:
			out[@"blocks"] = TGWebPageBlocks(((TDPageBlockDetails *)block).blocks);
			out[@"isOpen"] = @(((TDPageBlockDetails *)block).isOpen);
			break;
		case TDPageBlockKindPageBlockList: {
			NSMutableArray *items = [NSMutableArray array];
			for (TDPageBlockListItem *item in ((TDPageBlockList *)block).items) {
				NSMutableDictionary *flat = [NSMutableDictionary dictionary];
				TGWebPageSetString(flat, @"label", item.label);
				flat[@"blocks"] = TGWebPageBlocks(item.blocks);
				[items addObject:flat];
			}
			out[@"items"] = items;
			break;
		}
		case TDPageBlockKindPageBlockChatLink: {
			TDPageBlockChatLink *link = (TDPageBlockChatLink *)block;
			TGWebPageSetString(out, @"title", link.title);
			TGWebPageSetString(out, @"username", link.username);
			NSNumber *photoId = TGWebPageFileId(link.photo.small);
			if (photoId)
				out[@"photoFileId"] = photoId;
			break;
		}
		case TDPageBlockKindPageBlockTable: {
			TDPageBlockTable *table = (TDPageBlockTable *)block;
			TGWebPageMergeRich(out, table.caption, @"captionText", @"captionRuns");
			out[@"isBordered"] = @(table.isBordered);
			out[@"isStriped"] = @(table.isStriped);
			NSMutableArray *rows = [NSMutableArray array];
			for (NSArray<TDPageBlockTableCell *> *cells in table.cells) {
				NSMutableArray *row = [NSMutableArray array];
				for (TDPageBlockTableCell *cell in cells) {
					NSMutableDictionary *flat = [NSMutableDictionary dictionary];
					TGWebPageMergeRich(flat, cell.text, @"text", @"runs");
					flat[@"isHeader"] = @(cell.isHeader);
					flat[@"colspan"] = @(cell.colspan);
					flat[@"rowspan"] = @(cell.rowspan);
					TGWebPageSetString(flat, @"align", TGWebPageKindName(cell.align.typeName, @"pageBlockHorizontalAlignment"));
					TGWebPageSetString(flat, @"valign", TGWebPageKindName(cell.valign.typeName, @"pageBlockVerticalAlignment"));
					[row addObject:flat];
				}
				[rows addObject:row];
			}
			out[@"rows"] = rows;
			break;
		}
		case TDPageBlockKindPageBlockRelatedArticles: {
			NSMutableArray *articles = [NSMutableArray array];
			for (TDPageBlockRelatedArticle *article in ((TDPageBlockRelatedArticles *)block).articles) {
				NSMutableDictionary *flat = [NSMutableDictionary dictionary];
				TGWebPageSetString(flat, @"url", article.url);
				TGWebPageSetString(flat, @"title", article.title);
				TGWebPageSetString(flat, @"description", article.descriptionValue);
				TGWebPageSetString(flat, @"author", article.author);
				flat[@"publishDate"] = @(article.publishDate);
				TGWebPageAddPhoto(flat, article.photo);
				[articles addObject:flat];
			}
			out[@"articles"] = articles;
			break;
		}
		case TDPageBlockKindPageBlockMap: {
			TDPageBlockMap *map = (TDPageBlockMap *)block;
			TGWebPageMergeCaption(out, map.caption);
			out[@"latitude"] = @(map.location.latitude);
			out[@"longitude"] = @(map.location.longitude);
			out[@"zoom"] = @(map.zoom);
			out[@"width"] = @(map.width);
			out[@"height"] = @(map.height);
			break;
		}
		case TDPageBlockKindPageBlockDocument:
			TGWebPageMergeCaption(out, ((TDPageBlockDocument *)block).caption);
			break;
		default:
			break;
	}
	return out;
}

NSDictionary *TGWebPageInstantView(TDWebPageInstantView *view) {
	if (!view)
		return nil;
	NSMutableDictionary *out = [NSMutableDictionary dictionary];
	out[@"blocks"] = TGWebPageBlocks(view.blocks);
	out[@"viewCount"] = @(view.viewCount);
	out[@"version"] = @(view.version);
	out[@"isRtl"] = @(view.isRtl);
	out[@"isFull"] = @(view.isFull);
	return out;
}
