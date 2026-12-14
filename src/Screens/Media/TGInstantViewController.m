#import "TDError.h"
#import "TGCustomEmojiImageSource.h"
#import "TGRichTextRenderer.h"
#import "TGMessageModel.h"
#import "TGPageBlocks.h"
#import "TGClient+Contacts.h"
#import "TGClient+ChatState.h"
#import "TGInstantViewRemeasure.h"
#import "TGInstantViewController.h"
#import "TGContactsService.h"
#import "TGFileDownloadService.h"
#import "TGWebLinkService.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+WebLinks.h"
#import "TGTheme.h"
#import "TGWebViewController.h"
#import "TGImageDecode.h"
#import <ImageIO/ImageIO.h>
#import "TGInstantViewPresenter.h"
#import "TGInstantViewRowBridge.h"
#import "TGInstantViewCellBase.h"
#import "TGInstantViewItem.h"
#import "TGWebViewController.h"
#import "TGEmoji.h"
#import "TGRichText.h"
#import "TGProfileViewController.h"
#import "TGHexColour.h"
#import "TDLib.h"

static const CGFloat kPreviewBar = 2.0f;

@interface TGInstantViewTextCell : UITableViewCell
@property (nonatomic, assign) CGPoint lastTouchInCell;
@property (nonatomic, assign) BOOL lastTouchKnown;
@end

@implementation TGInstantViewTextCell

- (void)touchesBegan:(NSSet *)touches withEvent:(UIEvent *)event {
	UITouch *touch = [touches anyObject];
	if (touch) {
		self.lastTouchInCell = [touch locationInView:self.contentView];
		self.lastTouchKnown = YES;
	}
	[super touchesBegan:touches withEvent:event];
}

- (void)prepareForReuse {
	[super prepareForReuse];
	self.lastTouchKnown = NO;
}

@end

@interface TGInstantViewController () <TGInstantViewRowBridgeDelegate>
@end

@implementation TGInstantViewController {
	UITableView *_table;
	NSArray<TDPageBlock *> *_blocks;
	NSMutableArray *_heights;
	NSMutableDictionary *_images;
	NSMutableSet *_imagesRequested;
	UILabel *_placeholder;
	TGInstantViewPresenter *_presenter;
	TGInstantViewRowBridge *_rowBridge;
	CGFloat _measuredWidth;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	self.view.backgroundColor = [UIColor whiteColor];
	_images = [NSMutableDictionary dictionary];
	_imagesRequested = [NSMutableSet set];
	_blocks = @[];
	_heights = [NSMutableArray array];
	_presenter = [[TGInstantViewPresenter alloc] init];
	_rowBridge = [[TGInstantViewRowBridge alloc] initWithPresenter:_presenter];
	_rowBridge.delegate = self;

	NSString *host = [[NSURL URLWithString:(self.url ?: @"")] host] ?: TGStr_InstantPage_Title();
	self.title = self.readerTitle.length ? self.readerTitle : host;

	_table = [[UITableView alloc] initWithFrame:self.view.bounds
										  style:UITableViewStylePlain];
	_table.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	_table.separatorStyle = UITableViewCellSeparatorStyleNone;
	_table.backgroundColor = [UIColor whiteColor];
	_table.dataSource = self;
	_table.delegate = self;
	[self.view addSubview:_table];

	_placeholder = [[UILabel alloc] initWithFrame:CGRectMake(0, 120, self.view.bounds.size.width, 20)];
	_placeholder.textAlignment = NSTextAlignmentCenter;
	_placeholder.backgroundColor = [UIColor clearColor];
	_placeholder.textColor = TGColourFromHex(0x999999);
	_placeholder.text = TGStr_Channel_NotificationLoading();
	[self.view addSubview:_placeholder];

	if (self.presetBlocks) {
		[self adoptBlocks:self.presetBlocks];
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
		[strongSelf adoptBlocks:blocks];
	}];
}

- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];
	if (TGInstantViewNeedsRemeasure(self.view.bounds.size.width, _measuredWidth, _blocks.count))
		[self adoptBlocks:_blocks];
}

- (void)adoptBlocks:(NSArray<TDPageBlock *> *)blocks {
	CGFloat width = self.view.bounds.size.width;
	if (width < 1)
		return;
	_measuredWidth = width;
	__weak typeof(self) weakSelf = self;
	dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
		NSMutableArray *heights = [NSMutableArray array];
		for (TDPageBlock *block in blocks)
			[heights addObject:@([TGInstantViewController heightForBlock:block width:width])];
		dispatch_async(dispatch_get_main_queue(), ^{
			TGInstantViewController *strongSelf = weakSelf;
			if (!strongSelf || fabs(strongSelf->_measuredWidth - width) > 0.5f)
				return;
			strongSelf->_blocks = blocks;
			strongSelf->_heights = heights;
			[strongSelf->_presenter updateWithBlocks:blocks width:width];
			strongSelf->_placeholder.hidden = YES;
			[strongSelf->_table reloadData];
		});
	});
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
													 expandedBlocks:nil emojiSource:[TGCustomEmojiImageSource new]];
		return ceil(layout.size.height) + 11 + top;
	}
	CGSize s = [text sizeWithFont:[self fontForBlock:block]
				constrainedToSize:CGSizeMake(textWidth, 20000)
					lineBreakMode:NSLineBreakByWordWrapping];
	return ceil(s.height) + 11 + top;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	return _blocks.count;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
	if (indexPath.row >= (NSInteger)_heights.count)
		return 0;
	return [_heights[indexPath.row] floatValue];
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
				[innerSelf->_table reloadData];
			});
		});
	}];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	if ([_rowBridge ownsRowAtIndex:indexPath.row])
		return [_rowBridge cellForRow:indexPath.row inTable:tableView];

	static NSString *reuse = @"TGInstantBlock";
	TGInstantViewTextCell *cell = (TGInstantViewTextCell *)[tableView dequeueReusableCellWithIdentifier:reuse];
	if (!cell) {
		cell = [[TGInstantViewTextCell alloc] initWithStyle:UITableViewCellStyleDefault
											reuseIdentifier:reuse];
		cell.selectionStyle = UITableViewCellSelectionStyleNone;
		cell.backgroundColor = [UIColor whiteColor];

		TGEmojiLabel *body = [[TGEmojiLabel alloc] init];
		body.tag = 0x8001;
		body.numberOfLines = 0;
		body.backgroundColor = [UIColor clearColor];
		[cell.contentView addSubview:body];

		UIView *bar = [[UIView alloc] init];
		bar.tag = 0x8002;
		bar.backgroundColor = TGColourFromHex(0x0E7ACD);
		bar.hidden = YES;
		[cell.contentView addSubview:bar];

		UIImageView *picture = [[UIImageView alloc] init];
		picture.tag = 0x8003;
		picture.contentMode = UIViewContentModeScaleAspectFill;
		picture.clipsToBounds = YES;
		picture.hidden = YES;
		[cell.contentView addSubview:picture];

		UILabel *caption = [[UILabel alloc] init];
		caption.tag = 0x8004;
		caption.numberOfLines = 0;
		caption.font = [UIFont systemFontOfSize:13];
		caption.textColor = TGColourFromHex(0x697487);
		caption.backgroundColor = [UIColor clearColor];
		caption.hidden = YES;
		[cell.contentView addSubview:caption];
	}

	TGEmojiLabel *body = (TGEmojiLabel *)[cell.contentView viewWithTag:0x8001];
	UIView *bar = [cell.contentView viewWithTag:0x8002];
	UIImageView *picture = (UIImageView *)[cell.contentView viewWithTag:0x8003];
	UILabel *caption = (UILabel *)[cell.contentView viewWithTag:0x8004];
	body.hidden = YES;
	body.richLayout = nil;
	bar.hidden = YES;
	picture.hidden = YES;
	caption.hidden = YES;
	cell.backgroundColor = [UIColor whiteColor];

	if (indexPath.row >= (NSInteger)_blocks.count)
		return cell;
	TDPageBlock *block = _blocks[indexPath.row];
	CGFloat height = [_heights[indexPath.row] floatValue];
	CGFloat width = tableView.bounds.size.width;

	if (block.kind == TDPageBlockKindPageBlockDivider) {
		bar.hidden = NO;
		bar.backgroundColor = [[TGTheme shared] separatorColour];
		bar.frame = CGRectMake(15, 8, width - 30, 1);
		return cell;
	}

	if ([TGInstantViewController blockIsMedia:block]) {
		[self fetchImageForBlock:block];
		NSNumber *fileId = TGPageMediaFileId(block);
		UIImage *image = fileId ? _images[fileId] : nil;
		NSString *text = TGPageRichText(TGPageMediaCaptionText(block), nil);
		CGFloat captionH = 0;
		if (text.length) {
			CGSize s = [text sizeWithFont:[UIFont systemFontOfSize:13]
						constrainedToSize:CGSizeMake(width - 30, 200)
							lineBreakMode:NSLineBreakByWordWrapping];
			captionH = s.height + 6;
		}
		CGFloat pictureH = MAX(0, height - captionH - 11);
		picture.hidden = NO;
		picture.image = image;
		picture.backgroundColor = image ? [UIColor clearColor] : TGColourFromHex(0xEEF1F4);
		picture.frame = CGRectMake(0, 5, width, pictureH);
		if (text.length) {
			caption.hidden = NO;
			caption.text = text;
			caption.frame = CGRectMake(15, 5 + pictureH + 6, width - 30, captionH - 6);
		}
		return cell;
	}

	if (![TGInstantViewController blockIsText:block]) {
		body.hidden = NO;
		body.font = [UIFont systemFontOfSize:15];
		body.textColor = TGColourFromHex(0x141617);
		NSString *title = TGPageRichText(TGPageBlockText(block), nil);
		body.text = title.length
			? TGStr_Chat_TapToOpenInSafari(title)
			: TGStr_Chat_TapToOpenInSafariGeneric();
		body.frame = CGRectMake(15, 8, width - 30, 50);
		cell.backgroundColor = TGColourFromHex(0xEEF1F4);
		return cell;
	}

	NSString *text = [TGInstantViewController textOfBlock:block];
	CGFloat inset = 15;
	if (block.kind == TDPageBlockKindPageBlockBlockQuote || block.kind == TDPageBlockKindPageBlockPullQuote) {
		inset += 10;
		bar.hidden = NO;
		bar.backgroundColor = TGColourFromHex(0x0E7ACD);
		bar.frame = CGRectMake(15, 4, kPreviewBar, MAX(0, height - 11));
	}
	if (block.kind == TDPageBlockKindPageBlockList)
		inset += 20;

	CGFloat top = block.kind == TDPageBlockKindPageBlockSectionHeading ? 12 : 4;
	body.hidden = NO;
	body.font = [TGInstantViewController fontForBlock:block];
	body.textColor = [TGInstantViewController colourForBlock:block];
	body.text = block.kind == TDPageBlockKindPageBlockKicker ? text.uppercaseString : text;
	body.backgroundColor = block.kind == TDPageBlockKindPageBlockPreformatted
		? TGColourFromHex(0xEEF1F4)
		: [UIColor clearColor];
	body.frame = CGRectMake(inset, top, [TGInstantViewController textWidthForBlock:block width:width],
		MAX(0, height - 11 - (top - 4)));

	NSArray<TDTextEntity *> *entities = [TGInstantViewController styledEntitiesForBlock:block];
	if (entities.count) {
		TGRichTextPalette *palette = [TGRichTextPalette paletteWithFont:body.font
																  colour:body.textColor
															  linkColour:TGColourFromHex(0x0E7ACD)
															accentColour:TGColourFromHex(0x0E7ACD)];
		NSAttributedString *styled = TGRichTextBuild(text, entities, palette, YES);
		body.richLayout = [TGRichTextLayout layoutWithText:styled
													  width:body.frame.size.width
												   maxLines:0
												  alignment:NSTextAlignmentLeft
											 expandedBlocks:nil emojiSource:[TGCustomEmojiImageSource new]];
	}
	return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	if (indexPath.row >= (NSInteger)_blocks.count)
		return;
	TDPageBlock *block = _blocks[indexPath.row];
	if ([TGInstantViewController blockIsText:block]) {
		[self followTappedRichLinkAtIndexPath:indexPath];
		return;
	}
	NSString *link = TGPageBlockURL(block) ?: self.url;
	if (link.length)
		[TGWebViewController openURLString:link fromViewController:self];
}

- (void)followTappedRichLinkAtIndexPath:(NSIndexPath *)indexPath {
	UITableViewCell *cell = [_table cellForRowAtIndexPath:indexPath];

	TGEmojiLabel *body = nil;
	BOOL touchKnown = NO;
	CGPoint touchInCell = CGPointZero;

	if ([cell isKindOfClass:TGInstantViewTextCell.class]) {
		TGInstantViewTextCell *textCell = (TGInstantViewTextCell *)cell;
		touchKnown = textCell.lastTouchKnown;
		touchInCell = textCell.lastTouchInCell;
		textCell.lastTouchKnown = NO;
		body = (TGEmojiLabel *)[cell.contentView viewWithTag:0x8001];
	} else if ([cell isKindOfClass:TGInstantViewCellBase.class]) {
		TGInstantViewCellBase *blockCell = (TGInstantViewCellBase *)cell;
		touchKnown = blockCell.lastTouchKnown;
		touchInCell = blockCell.lastTouchInCell;
		blockCell.lastTouchKnown = NO;
		body = blockCell.body;
	} else {
		return;
	}

	if (!touchKnown)
		return;

	TGRichTextLayout *layout = body.richLayout;
	if (!layout || body.hidden)
		return;

	CGPoint point = [body convertPoint:touchInCell fromView:cell.contentView];
	NSDictionary *link = [[TGRichTextRenderer rendererWithLayout:layout] linkAtPoint:point inRect:body.bounds];
	if (link)
		[self followInstantViewRichLink:link];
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
		[_table setContentOffset:CGPointZero animated:YES];
		return;
	}
	for (NSUInteger i = 0; i < _blocks.count; i++) {
		TDPageBlock *candidate = _blocks[i];
		if (candidate.kind == TDPageBlockKindPageBlockAnchor &&
			[((TDPageBlockAnchor *)candidate).name isEqualToString:anchor]) {
			[_table scrollToRowAtIndexPath:[NSIndexPath indexPathForRow:i inSection:0]
						   atScrollPosition:UITableViewScrollPositionTop
								   animated:YES];
			return;
		}
	}
}

- (UIImage *)instantViewRowBridge:(TGInstantViewRowBridge *)bridge imageForFileId:(long long)fileId {
	[self fetchImageForFileId:fileId];
	return _images[@(fileId)];
}

- (void)didReceiveMemoryWarning {
	[super didReceiveMemoryWarning];
	[_images removeAllObjects];
	[_imagesRequested removeAllObjects];
	[_table reloadData];
}

@end
