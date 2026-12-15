#import "TDError.h"
#import "TGCustomEmojiImageSource.h"
#import "TGEmoji.h"
#import "TGPageBlocks.h"
#import "TGClient+Contacts.h"
#import "TGClient+ChatState.h"
#import "TGInstantViewRemeasure.h"
#import "TGInstantViewController.h"
#import "TGInstantViewPageContent.h"
#import "TGInstantViewPageRow.h"
#import "TGContactsService.h"
#import "TGFileDownloadService.h"
#import "TGWebLinkService.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+WebLinks.h"
#import "TGWebViewController.h"
#import "TGImageDecode.h"
#import <ImageIO/ImageIO.h>
#import "TGInstantViewPresenter.h"
#import "TGInstantViewItem.h"
#import "TGRichText.h"
#import "TGProfileViewController.h"
#import "TGHexColour.h"
#import "TDLib.h"

@implementation TGInstantViewController {
	NSArray<TDPageBlock *> *_blocks;
	NSMutableArray *_heights;
	NSMutableDictionary *_images;
	NSMutableSet *_imagesRequested;
	TGInstantViewPresenter *_presenter;
	CGFloat _measuredWidth;
	BOOL _loaded;
	NSArray<TDPageBlock *> *_pendingBlocks;
	void (^_pendingCompletion)(void);
}

- (instancetype)init {
	self = [super init];
	if (self) {
		self.bridge = self;
		_images = [NSMutableDictionary dictionary];
		_imagesRequested = [NSMutableSet set];
		_blocks = @[];
		_heights = [NSMutableArray array];
		_presenter = [[TGInstantViewPresenter alloc] init];
	}
	return self;
}

+ (BOOL)blockIsText:(TDPageBlock *)block {
	switch (block.kind) {
		case TDPageBlockKindPageBlockTitle:
		case TDPageBlockKindPageBlockSubtitle:
		case TDPageBlockKindPageBlockAuthorDate:
		case TDPageBlockKindPageBlockKicker:
		case TDPageBlockKindPageBlockHeader:
		case TDPageBlockKindPageBlockSubheader:
		case TDPageBlockKindPageBlockSectionHeading:
		case TDPageBlockKindPageBlockParagraph:
		case TDPageBlockKindPageBlockPreformatted:
		case TDPageBlockKindPageBlockFooter:
		case TDPageBlockKindPageBlockBlockQuote:
		case TDPageBlockKindPageBlockPullQuote:
		case TDPageBlockKindPageBlockList:
			return YES;
		case TDPageBlockKindUnknown:
		case TDPageBlockKindPageBlockAnchor:
		case TDPageBlockKindPageBlockAnimation:
		case TDPageBlockKindPageBlockAudio:
		case TDPageBlockKindPageBlockButtonRow:
		case TDPageBlockKindPageBlockChatLink:
		case TDPageBlockKindPageBlockCollage:
		case TDPageBlockKindPageBlockCover:
		case TDPageBlockKindPageBlockDetails:
		case TDPageBlockKindPageBlockDivider:
		case TDPageBlockKindPageBlockDocument:
		case TDPageBlockKindPageBlockEmbedded:
		case TDPageBlockKindPageBlockEmbeddedPost:
		case TDPageBlockKindPageBlockExpandableBlockQuote:
		case TDPageBlockKindPageBlockMap:
		case TDPageBlockKindPageBlockMathematicalExpression:
		case TDPageBlockKindPageBlockPhoto:
		case TDPageBlockKindPageBlockRelatedArticles:
		case TDPageBlockKindPageBlockSlideshow:
		case TDPageBlockKindPageBlockTable:
		case TDPageBlockKindPageBlockThinking:
		case TDPageBlockKindPageBlockUnsupported:
		case TDPageBlockKindPageBlockVideo:
		case TDPageBlockKindPageBlockVoiceNote:
			return NO;
	}
}

+ (BOOL)blockIsMedia:(TDPageBlock *)block {
	switch (block.kind) {
		case TDPageBlockKindPageBlockPhoto:
		case TDPageBlockKindPageBlockCover:
		case TDPageBlockKindPageBlockAnimation:
		case TDPageBlockKindPageBlockVideo:
			return YES;
		case TDPageBlockKindUnknown:
		case TDPageBlockKindPageBlockAnchor:
		case TDPageBlockKindPageBlockAudio:
		case TDPageBlockKindPageBlockAuthorDate:
		case TDPageBlockKindPageBlockBlockQuote:
		case TDPageBlockKindPageBlockButtonRow:
		case TDPageBlockKindPageBlockChatLink:
		case TDPageBlockKindPageBlockCollage:
		case TDPageBlockKindPageBlockDetails:
		case TDPageBlockKindPageBlockDivider:
		case TDPageBlockKindPageBlockDocument:
		case TDPageBlockKindPageBlockEmbedded:
		case TDPageBlockKindPageBlockEmbeddedPost:
		case TDPageBlockKindPageBlockExpandableBlockQuote:
		case TDPageBlockKindPageBlockFooter:
		case TDPageBlockKindPageBlockHeader:
		case TDPageBlockKindPageBlockKicker:
		case TDPageBlockKindPageBlockList:
		case TDPageBlockKindPageBlockMap:
		case TDPageBlockKindPageBlockMathematicalExpression:
		case TDPageBlockKindPageBlockParagraph:
		case TDPageBlockKindPageBlockPreformatted:
		case TDPageBlockKindPageBlockPullQuote:
		case TDPageBlockKindPageBlockRelatedArticles:
		case TDPageBlockKindPageBlockSectionHeading:
		case TDPageBlockKindPageBlockSlideshow:
		case TDPageBlockKindPageBlockSubheader:
		case TDPageBlockKindPageBlockSubtitle:
		case TDPageBlockKindPageBlockTable:
		case TDPageBlockKindPageBlockThinking:
		case TDPageBlockKindPageBlockTitle:
		case TDPageBlockKindPageBlockUnsupported:
		case TDPageBlockKindPageBlockVoiceNote:
			return NO;
	}
}

+ (UIFont *)fontForBlock:(TDPageBlock *)block {
	switch (block.kind) {
		case TDPageBlockKindPageBlockTitle:
			return [UIFont boldSystemFontOfSize:19];
		case TDPageBlockKindPageBlockSubtitle:
			return [UIFont systemFontOfSize:15];
		case TDPageBlockKindPageBlockAuthorDate:
			return [UIFont systemFontOfSize:13];
		case TDPageBlockKindPageBlockKicker:
			return [UIFont boldSystemFontOfSize:12];
		case TDPageBlockKindPageBlockHeader:
		case TDPageBlockKindPageBlockSectionHeading:
			return [UIFont boldSystemFontOfSize:17];
		case TDPageBlockKindPageBlockSubheader:
			return [UIFont boldSystemFontOfSize:15];
		case TDPageBlockKindPageBlockPreformatted:
			return [UIFont fontWithName:@"Courier" size:13];
		case TDPageBlockKindPageBlockBlockQuote:
		case TDPageBlockKindPageBlockPullQuote:
			return [UIFont italicSystemFontOfSize:15];
		case TDPageBlockKindPageBlockFooter:
			return [UIFont systemFontOfSize:13];
		case TDPageBlockKindUnknown:
		case TDPageBlockKindPageBlockAnchor:
		case TDPageBlockKindPageBlockAnimation:
		case TDPageBlockKindPageBlockAudio:
		case TDPageBlockKindPageBlockButtonRow:
		case TDPageBlockKindPageBlockChatLink:
		case TDPageBlockKindPageBlockCollage:
		case TDPageBlockKindPageBlockCover:
		case TDPageBlockKindPageBlockDetails:
		case TDPageBlockKindPageBlockDivider:
		case TDPageBlockKindPageBlockDocument:
		case TDPageBlockKindPageBlockEmbedded:
		case TDPageBlockKindPageBlockEmbeddedPost:
		case TDPageBlockKindPageBlockExpandableBlockQuote:
		case TDPageBlockKindPageBlockList:
		case TDPageBlockKindPageBlockMap:
		case TDPageBlockKindPageBlockMathematicalExpression:
		case TDPageBlockKindPageBlockParagraph:
		case TDPageBlockKindPageBlockPhoto:
		case TDPageBlockKindPageBlockRelatedArticles:
		case TDPageBlockKindPageBlockSlideshow:
		case TDPageBlockKindPageBlockTable:
		case TDPageBlockKindPageBlockThinking:
		case TDPageBlockKindPageBlockUnsupported:
		case TDPageBlockKindPageBlockVideo:
		case TDPageBlockKindPageBlockVoiceNote:
			return [UIFont systemFontOfSize:15];
	}
}

+ (UIColor *)colourForBlock:(TDPageBlock *)block {
	switch (block.kind) {
		case TDPageBlockKindPageBlockKicker:
			return TGColourFromHex(0x0E7ACD);
		case TDPageBlockKindPageBlockSubtitle:
			return TGColourFromHex(0x62768A);
		case TDPageBlockKindPageBlockAuthorDate:
			return TGColourFromHex(0x999999);
		case TDPageBlockKindPageBlockFooter:
			return TGColourFromHex(0x697487);
		case TDPageBlockKindUnknown:
		case TDPageBlockKindPageBlockAnchor:
		case TDPageBlockKindPageBlockAnimation:
		case TDPageBlockKindPageBlockAudio:
		case TDPageBlockKindPageBlockBlockQuote:
		case TDPageBlockKindPageBlockButtonRow:
		case TDPageBlockKindPageBlockChatLink:
		case TDPageBlockKindPageBlockCollage:
		case TDPageBlockKindPageBlockCover:
		case TDPageBlockKindPageBlockDetails:
		case TDPageBlockKindPageBlockDivider:
		case TDPageBlockKindPageBlockDocument:
		case TDPageBlockKindPageBlockEmbedded:
		case TDPageBlockKindPageBlockEmbeddedPost:
		case TDPageBlockKindPageBlockExpandableBlockQuote:
		case TDPageBlockKindPageBlockHeader:
		case TDPageBlockKindPageBlockList:
		case TDPageBlockKindPageBlockMap:
		case TDPageBlockKindPageBlockMathematicalExpression:
		case TDPageBlockKindPageBlockParagraph:
		case TDPageBlockKindPageBlockPhoto:
		case TDPageBlockKindPageBlockPreformatted:
		case TDPageBlockKindPageBlockPullQuote:
		case TDPageBlockKindPageBlockRelatedArticles:
		case TDPageBlockKindPageBlockSectionHeading:
		case TDPageBlockKindPageBlockSlideshow:
		case TDPageBlockKindPageBlockSubheader:
		case TDPageBlockKindPageBlockTable:
		case TDPageBlockKindPageBlockThinking:
		case TDPageBlockKindPageBlockTitle:
		case TDPageBlockKindPageBlockUnsupported:
		case TDPageBlockKindPageBlockVideo:
		case TDPageBlockKindPageBlockVoiceNote:
			return TGColourFromHex(0x141617);
	}
}

+ (NSString *)textOfBlock:(TDPageBlock *)block {
	NSString *trimmed = nil;
	if (block.kind == TDPageBlockKindPageBlockList) {
		NSMutableString *lines = [NSMutableString string];
		for (TDPageBlockListItem *item in ((TDPageBlockList *)block).items) {
			NSString *label = item.label.length ? item.label : @"•";
			NSMutableString *body = [NSMutableString string];
			for (TDPageBlock *nested in item.blocks) {
				NSString *text = TGPageRichText(TGPageBlockText(nested), nil);
				if (text.length)
					[body appendFormat:@"%@ ", text];
			}
			[lines appendFormat:@"%@  %@\n", label, [body stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]]];
		}
		trimmed = [lines stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	} else if (block.kind == TDPageBlockKindPageBlockBlockQuote || block.kind == TDPageBlockKindPageBlockPullQuote) {
		NSString *own = TGPageRichText(TGPageBlockText(block), nil);
		if (own.length)
			return own;
		NSMutableString *body = [NSMutableString string];
		NSArray<TDPageBlock *> *nested = block.kind == TDPageBlockKindPageBlockBlockQuote
			? ((TDPageBlockBlockQuote *)block).blocks
			: @[];
		for (TDPageBlock *inner in nested) {
			NSString *text = TGPageRichText(TGPageBlockText(inner), nil);
			if (text.length)
				[body appendFormat:@"%@\n", text];
		}
		trimmed = [body stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	} else {
		return TGPageRichText(TGPageBlockText(block), nil);
	}
	return trimmed;
}

+ (CGFloat)textWidthForBlock:(TDPageBlock *)block width:(CGFloat)width {
	CGFloat inset = 15;
	if (block.kind == TDPageBlockKindPageBlockBlockQuote || block.kind == TDPageBlockKindPageBlockPullQuote)
		inset += 10;
	if (block.kind == TDPageBlockKindPageBlockList)
		inset += 20;
	return width - inset - 15;
}

+ (NSArray<TDTextEntity *> *)styledEntitiesForBlock:(TDPageBlock *)block {
	if (block.kind == TDPageBlockKindPageBlockKicker)
		return nil;
	NSArray<TDTextEntity *> *entities = nil;
	TGPageRichText(TGPageBlockText(block), &entities);
	return entities;
}

+ (CGFloat)heightForBlock:(TDPageBlock *)block width:(CGFloat)width {
	if (block.kind == TDPageBlockKindPageBlockDivider)
		return 17;
	if (block.kind == TDPageBlockKindPageBlockAnchor)
		return 0;
	if ([self blockIsMedia:block]) {
		NSInteger mediaWidth = 0, mediaHeight = 0;
		TGPageMediaSize(block, &mediaWidth, &mediaHeight);
		CGFloat w = mediaWidth, h = mediaHeight;
		CGFloat picture = (w > 1 && h > 1) ? MIN(width * (h / w), width) : 180;
		NSString *caption = TGPageRichText(TGPageMediaCaptionText(block), nil);
		CGFloat captionH = 0;
		if (caption.length) {
			CGSize s = [caption sizeWithFont:[UIFont systemFontOfSize:13]
						   constrainedToSize:CGSizeMake(width - 30, 200)
							   lineBreakMode:NSLineBreakByWordWrapping];
			captionH = s.height + 6;
		}
		return ceil(picture) + captionH + 11;
	}
	if (![self blockIsText:block])
		return 66;

	NSString *text = [self textOfBlock:block];
	if (!text.length)
		return 0;
	CGFloat top = block.kind == TDPageBlockKindPageBlockSectionHeading ? 8 : 0;
	CGFloat textWidth = [self textWidthForBlock:block width:width];
	NSArray<TDTextEntity *> *entities = [self styledEntitiesForBlock:block];
	if (entities.count) {
		UIFont *font = [self fontForBlock:block];
		TGRichTextPalette *palette = [TGRichTextPalette paletteWithFont:font
																  colour:[self colourForBlock:block]
															  linkColour:TGColourFromHex(0x0E7ACD)
															accentColour:TGColourFromHex(0x0E7ACD)];
		NSAttributedString *styled = TGRichTextBuild(text, entities, palette, YES);
		TGRichTextLayout *layout = [TGRichTextLayout layoutWithText:styled
															  width:textWidth
														   maxLines:0
														  alignment:NSTextAlignmentLeft
													 expandedBlocks:nil emojiSource:[TGCustomEmojiImageSource new]
															 glyphs:TGEmojiSystemGlyphs()];
		return ceil(layout.size.height) + 11 + top;
	}
	CGSize s = [text sizeWithFont:[self fontForBlock:block]
				constrainedToSize:CGSizeMake(textWidth, 20000)
					lineBreakMode:NSLineBreakByWordWrapping];
	return ceil(s.height) + 11 + top;
}

- (void)fetchImageForBlock:(TDPageBlock *)block {
	NSNumber *blockFileId = TGPageMediaFileId(block);
	if (!blockFileId)
		return;
	[self fetchImageForFileId:blockFileId.longLongValue];
}

- (void)fetchImageForFileId:(long long)fileIdValue {
	if (fileIdValue == 0)
		return;
	NSNumber *fileId = @(fileIdValue);
	if (_images[fileId] || [_imagesRequested containsObject:fileId])
		return;
	[_imagesRequested addObject:fileId];

	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService downloadFile:fileId.longLongValue completion:^(NSString *path) {
		TGInstantViewController *strongSelf = weakSelf;
		if (!strongSelf || !path)
			return;
		dispatch_async(TGImageDecodeQueue(), ^{
			UIImage *image = nil;
			CGImageSourceRef source = CGImageSourceCreateWithURL(
				(__bridge CFURLRef)[NSURL fileURLWithPath:path], NULL);
			if (source) {
				NSDictionary *options = @{
					(id)kCGImageSourceCreateThumbnailFromImageAlways : @YES,
					(id)kCGImageSourceThumbnailMaxPixelSize : @640,
				};
				CGImageRef thumb = CGImageSourceCreateThumbnailAtIndex(source, 0,
					(__bridge CFDictionaryRef)options);
				if (thumb) {
					image = [UIImage imageWithCGImage:thumb];
					CGImageRelease(thumb);
				}
				CFRelease(source);
			}
			if (!image)
				image = [UIImage imageWithContentsOfFile:path];
			if (!image)
				return;
			dispatch_async(dispatch_get_main_queue(), ^{
				TGInstantViewController *innerSelf = weakSelf;
				if (!innerSelf)
					return;
				innerSelf->_images[fileId] = image;
				[innerSelf refreshScreen];
			});
		});
	}];
}

- (void)followInstantViewRichLink:(NSDictionary *)link {
	NSString *kind = link[TGRichLinkKindKey];
	NSString *value = link[TGRichLinkValueKey];
	if (![kind isKindOfClass:NSString.class] || ![value isKindOfClass:NSString.class] || !value.length)
		return;

	if ([kind isEqualToString:@"url"]) {
		if ([value hasPrefix:TGPageAnchorLinkScheme]) {
			[self scrollToAnchorNamed:[value substringFromIndex:TGPageAnchorLinkScheme.length]];
			return;
		}
		[TGWebViewController openURLString:value fromViewController:self];
		return;
	}
	if ([kind isEqualToString:@"phone"]) {
		[TGWebViewController openURLString:[@"tel:" stringByAppendingString:value] fromViewController:self];
		return;
	}
	if ([kind isEqualToString:@"mention"]) {
		NSString *username = value.length > 1 ? [value substringFromIndex:1] : value;
		__weak typeof(self) weakSelf = self;
		TDInternalLinkTypePublicChat *linkType = [[TDInternalLinkTypePublicChat alloc] initWithChatUsername:username
																											 draftText:@""
																										   openProfile:NO
																										   unpaidMessagesToken:@""];
		[TGWebLinkService internalLinkWithType:linkType isHttp:YES completion:^(TDHttpUrl *link, TDError *error) {
			TGInstantViewController *strongSelf = weakSelf;
			if (!strongSelf || error || !link.url.length)
				return;
			[TGWebViewController openURLString:link.url fromViewController:strongSelf];
		}];
		return;
	}
	if ([kind isEqualToString:@"user"]) {
		[self openProfileForUserId:value.longLongValue];
	}
}

- (void)openProfileForUserId:(long long)userId {
	if (userId <= 0)
		return;
	UINavigationController *navigation = self.navigationController;
	if (!navigation)
		return;
	NSString *name = [TGContactsService nameForUserId:userId];
	__weak typeof(self) weakSelf = self;
	[TGContactsService privateChatWithUserId:userId completion:^(TDChat *chat, TDError *error) {
		TGInstantViewController *strongSelf = weakSelf;
		if (!strongSelf || error || !chat.identifier)
			return;
		[TGProfileViewController showProfileForChatId:chat.identifier
											   userId:userId
												title:name
										 inNavigation:navigation];
	}];
}

- (void)scrollToAnchorNamed:(NSString *)anchor {
	if (!anchor.length) {
		[self.tableView setContentOffset:CGPointZero animated:YES];
		return;
	}
	for (NSUInteger i = 0; i < _blocks.count; i++) {
		TDPageBlock *candidate = _blocks[i];
		if (candidate.kind == TDPageBlockKindPageBlockAnchor &&
			[((TDPageBlockAnchor *)candidate).name isEqualToString:anchor]) {
			[self.tableView scrollToRowAtIndexPath:[NSIndexPath indexPathForRow:i inSection:0]
								 atScrollPosition:UITableViewScrollPositionTop
										 animated:YES];
			return;
		}
	}
}

- (void)onLink:(id<TGInstantViewPageItem>)item value:(NSDictionary *)link {
	if (link) {
		[self followInstantViewRichLink:link];
		return;
	}
	NSString *url = TGPageBlockURL((TDPageBlock *)item.source) ?: self.url;
	if (url.length)
		[TGWebViewController openURLString:url fromViewController:self];
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	if (self.presetBlocks) {
		[self adoptBlocks:self.presetBlocks completion:^{
			completion(nil);
		}];
		return;
	}

	__weak typeof(self) weakSelf = self;
	[TGWebLinkService instantViewForUrl:self.url completion:^(TDWebPageInstantView *view, TDError *error) {
		TGInstantViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		NSArray<TDPageBlock *> *blocks = view.blocks;
		if (!blocks.count) {
			NSString *fallback = strongSelf.fallbackUrl.length ? strongSelf.fallbackUrl : strongSelf.url;
			[strongSelf.navigationController popViewControllerAnimated:NO];
			[TGWebViewController openURLString:fallback fromViewController:strongSelf.navigationController.topViewController];
			return;
		}
		[strongSelf adoptBlocks:blocks completion:^{
			completion(nil);
		}];
	}];
}

- (NSString *)pageTitle {
	NSString *host = [[NSURL URLWithString:(self.url ?: @"")] host] ?: TGStr_InstantPage_Title();
	return self.readerTitle.length ? self.readerTitle : host;
}

- (BOOL)isLoading {
	return !_loaded;
}

- (TGInstantViewPageContent *)content {
	TGInstantViewPageContent *content = [[TGInstantViewPageContent alloc] init];

	NSMutableArray *rows = [NSMutableArray arrayWithCapacity:_blocks.count];
	for (NSUInteger i = 0; i < _blocks.count; i++) {
		TDPageBlock *block = _blocks[i];
		TGInstantViewPageRow *row = [[TGInstantViewPageRow alloc] init];
		row.identifier = [NSString stringWithFormat:@"block%lu", (unsigned long)i];
		row.height = [_heights[i] integerValue];
		row.view = [_presenter itemAtRow:i];
		row.source = block;
		NSNumber *fileId = [TGInstantViewController blockIsMedia:block] ? TGPageMediaFileId(block) : nil;
		row.photo = fileId ? _images[fileId] : nil;
		[rows addObject:row];
	}
	content.blocks = rows;
	return content;
}

- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];
	if (_pendingBlocks) {
		NSArray<TDPageBlock *> *blocks = _pendingBlocks;
		void (^completion)(void) = _pendingCompletion;
		_pendingBlocks = nil;
		_pendingCompletion = nil;
		[self adoptBlocks:blocks completion:completion];
		return;
	}
	if (TGInstantViewNeedsRemeasure(self.view.bounds.size.width, _measuredWidth, _blocks.count))
		[self adoptBlocks:_blocks completion:nil];
}

- (void)adoptBlocks:(NSArray<TDPageBlock *> *)blocks completion:(void (^)(void))completion {
	CGFloat width = self.view.bounds.size.width;
	if (width < 1) {
		_pendingBlocks = blocks;
		_pendingCompletion = completion;
		return;
	}
	_measuredWidth = width;
	__weak typeof(self) weakSelf = self;
	dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
		NSMutableArray *heights = [NSMutableArray array];
		for (TDPageBlock *block in blocks)
			[heights addObject:@([TGInstantViewController heightForBlock:block width:width])];
		dispatch_async(dispatch_get_main_queue(), ^{
			TGInstantViewController *strongSelf = weakSelf;
			if (!strongSelf || fabs(strongSelf->_measuredWidth - width) > 0.5f) {
				if (completion)
					completion();
				return;
			}
			strongSelf->_blocks = blocks;
			strongSelf->_heights = heights;
			[strongSelf->_presenter updateWithBlocks:blocks width:width];
			strongSelf->_loaded = YES;
			for (TDPageBlock *block in blocks) {
				if ([TGInstantViewController blockIsMedia:block])
					[strongSelf fetchImageForBlock:block];
			}
			[strongSelf refreshScreen];
			if (completion)
				completion();
		});
	});
}

- (void)didReceiveMemoryWarning {
	[super didReceiveMemoryWarning];
	[_images removeAllObjects];
	[_imagesRequested removeAllObjects];
	[self refreshScreen];
}

@end
