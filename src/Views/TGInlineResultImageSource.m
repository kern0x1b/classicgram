#import "TGInlineResultImageSource.h"
#import "TGInlineResultItem.h"
#import "TGFileDownloadService.h"
#import "TGImageDecode.h"

static const CGFloat kInlineResultImageHeight = 44.0f;

@interface TGInlineResultImageSource ()

@property (nonatomic, strong) TGInlineResultItem *result;
@property (nonatomic, strong) UIImage *image;
@property (nonatomic, assign) BOOL loading;

@end

@implementation TGInlineResultImageSource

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

+ (instancetype)sourceWithResult:(TGInlineResultItem *)result {
	TGInlineResultImageSource *source = [[self alloc] init];
	source.result = result;
	return source;
}

- (UIImage *)rowImageForTitle:(NSString *)title {
	if (self.image)
		return self.image;
	NSNumber *thumbId = self.result.thumbnailFileId;
	if (!thumbId)
		return nil;
	UIImage *cached = [TGInlineResultImageSource thumbnails][thumbId];
	if (cached) {
		self.image = cached;
		return cached;
	}
	if (!self.loading)
		[self loadThumbnailWithFileId:thumbId];
	return nil;
}

- (CGFloat)rowImageHeight {
	return kInlineResultImageHeight;
}

- (CGFloat)rowImageCornerRadius {
	return 0.0f;
}

- (void)loadThumbnailWithFileId:(NSNumber *)thumbId {
	self.loading = YES;
	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService downloadFile:[thumbId longLongValue] completion:^(NSString *path) {
		if (!path.length) {
			dispatch_async(dispatch_get_main_queue(), ^{
				TGInlineResultImageSource *strongSelf = weakSelf;
				strongSelf.loading = NO;
			});
			return;
		}
		dispatch_async(TGImageDecodeQueue(), ^{
			UIImage *image = [UIImage imageWithContentsOfFile:path];
			dispatch_async(dispatch_get_main_queue(), ^{
				TGInlineResultImageSource *strongSelf = weakSelf;
				if (!strongSelf)
					return;
				strongSelf.loading = NO;
				if (!image)
					return;
				[[TGInlineResultImageSource thumbnails] setObject:image forKey:thumbId];
				strongSelf.image = image;
				[[NSNotificationCenter defaultCenter] postNotificationName:TGTableRowImageSourceDidChangeNotification object:strongSelf];
			});
		});
	}];
}

@end
