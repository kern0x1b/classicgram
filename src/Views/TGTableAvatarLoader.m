#import "TGTableAvatarLoader.h"
#import "TGContactRowMetrics.h"
#import "TGFileDownloadService.h"
#import "TGIcons.h"
#import "TGImageDecode.h"
#import "TGSettingsService.h"
#import "TGStringTruncation.h"

@interface TGTableAvatarLoader ()
@property (nonatomic, strong) NSMutableDictionary *photos;
@property (nonatomic, strong) NSMutableSet *requested;
@end

@implementation TGTableAvatarLoader

- (instancetype)init {
	self = [super init];
	if (self) {
		_photos = [NSMutableDictionary dictionary];
		_requested = [NSMutableSet set];
	}
	return self;
}

- (UIImage *)avatarForUserId:(int64_t)userId name:(NSString *)name {
	NSString *initials = name.length ? TGSafeFirstCharacter(name).uppercaseString : @"#";
	UIImage *placeholder = [TGIcons avatarWithInitials:initials size:kContactAvatar colourId:userId];
	if (!userId)
		return placeholder;

	NSNumber *key = [NSNumber numberWithLongLong:userId];
	UIImage *cached = self.photos[key];
	if (cached)
		return cached;
	if ([self.requested containsObject:key])
		return placeholder;

	NSNumber *fileId = [TGSettingsService photoFileIdForUserId:userId];
	if (!fileId)
		return placeholder;

	[self.requested addObject:key];
	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService downloadFile:fileId.longLongValue completion:^(NSString *path) {
		TGTableAvatarLoader *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf.requested removeObject:key];
		if (!path.length)
			return;
		dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
			@autoreleasepool {
				UIImage *thumb = TGDecodeSquareThumbnail(path, kContactAvatar);
				dispatch_async(dispatch_get_main_queue(), ^{
					TGTableAvatarLoader *innerSelf = weakSelf;
					if (!innerSelf || !thumb)
						return;
					innerSelf.photos[key] = thumb;
					if (innerSelf.photoLoaded)
						innerSelf.photoLoaded(userId);
				});
			}
		});
	}];
	return placeholder;
}

@end
