#import "TGStickerRowCell.h"
#import "TGStickerRowData.h"
#import "TGStickerThumbnailCache.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTheme.h"

static const CGFloat kThumbSide = 40.0f;

@implementation TGStickerRowCell {
	NSString *_uniqueId;
}

- (id)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:reuseIdentifier];
	if (self == nil)
		return nil;

	[[TGTheme shared] styleCell:self];
	self.accessoryType = UITableViewCellAccessoryNone;
	self.textLabel.font = [UIFont systemFontOfSize:24];
	self.imageView.contentMode = UIViewContentModeScaleAspectFit;

	return self;
}

- (void)configureWithSlotData:(id<TGTableSlotData>)slotData {
	TGStickerRowData *data = (TGStickerRowData *)slotData;
	self.textLabel.text = data.emoji;
	self.detailTextLabel.text = data.pending ? TGStr_Stickers_NotUploadedYet() : @"";
	self.imageView.image = nil;
	_uniqueId = data.uniqueId;

	if (data.pending) {
		self.imageView.image = [UIImage imageWithContentsOfFile:data.path];
		return;
	}
	if (!data.uniqueId.length)
		return;

	UIImage *cached = [TGStickerThumbnailCache cachedThumbnailForUniqueId:data.uniqueId side:kThumbSide];
	if (cached) {
		self.imageView.image = cached;
		return;
	}

	__weak TGStickerRowCell *weakSelf = self;
	NSString *uniqueId = data.uniqueId;
	[TGStickerThumbnailCache thumbnailForFileId:data.thumbFileId uniqueId:uniqueId side:kThumbSide
									 completion:^(UIImage *image) {
		TGStickerRowCell *strongSelf = weakSelf;
		if (!image || strongSelf == nil || ![strongSelf->_uniqueId isEqualToString:uniqueId])
			return;
		strongSelf.imageView.image = image;
		[strongSelf setNeedsLayout];
	}];
}

@end
