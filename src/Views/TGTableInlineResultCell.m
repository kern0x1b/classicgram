#import "TGTableInlineResultCell.h"
#import "TGTableInlineResultData.h"
#import "TGInlineResultItem.h"
#import "TGFileDownloadService.h"
#import "TGImageDecode.h"

@interface TGTableInlineResultCell ()

@property (nonatomic, copy) NSString *boundResultId;

@end

@implementation TGTableInlineResultCell

+ (NSMutableDictionary *)thumbnails {
	static NSMutableDictionary *thumbnails;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		thumbnails = [NSMutableDictionary dictionary];
	});
	return thumbnails;
}

+ (void)clearThumbnails {
	[[self thumbnails] removeAllObjects];
}

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	return [self initWithReuseIdentifier:reuseIdentifier];
}

- (void)configureWithSlotData:(id<TGTableSlotData>)data {
	TGInlineResultItem *result = ((TGTableInlineResultData *)data).result;
	self.boundResultId = result.identifier;
	self.imageView.image = nil;
	[self configureWithItem:result];
	[self loadThumbnailForResult:result];
}

- (void)loadThumbnailForResult:(TGInlineResultItem *)result {
	NSNumber *thumbId = result.thumbnailFileId;
	if (!thumbId)
		return;
	UIImage *cached = [TGTableInlineResultCell thumbnails][thumbId];
	if (cached) {
		self.imageView.image = cached;
		return;
	}
	NSString *resultId = result.identifier;
	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService downloadFile:[thumbId longLongValue] completion:^(NSString *path) {
		if (!path.length)
			return;
		dispatch_async(TGImageDecodeQueue(), ^{
			UIImage *image = [UIImage imageWithContentsOfFile:path];
			if (!image)
				return;
			dispatch_async(dispatch_get_main_queue(), ^{
				[[TGTableInlineResultCell thumbnails] setObject:image forKey:thumbId];
				TGTableInlineResultCell *cell = weakSelf;
				if (!cell || ![cell.boundResultId isEqualToString:resultId])
					return;
				cell.imageView.image = image;
				[cell setNeedsLayout];
			});
		});
	}];
}

@end
