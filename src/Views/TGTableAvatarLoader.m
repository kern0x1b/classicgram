#import "TGTableAvatarLoader.h"
#import "TGAvatarRowImage.h"
#import "TGContactRowMetrics.h"
#import "TGFileDownloadService.h"
#import "TGIcons.h"
#import "TGImageDecode.h"
#import "TGSettingsService.h"
#import "TGStringTruncation.h"
#import "TGTableRowImageSource.h"

@interface TGTableAvatarLoader ()
@property (nonatomic, strong) NSMutableDictionary *photos;
@property (nonatomic, strong) NSMutableSet *requested;
@property (nonatomic, strong) NSMutableDictionary *chatPhotos;
@property (nonatomic, strong) NSMutableSet *chatRequested;
@end

@implementation TGTableAvatarLoader

+ (instancetype)shared {
	static TGTableAvatarLoader *loader = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		loader = [[self alloc] init];
	});
	return loader;
}

- (instancetype)init {
	self = [super init];
	if (self) {
		_photos = [NSMutableDictionary dictionary];
		_requested = [NSMutableSet set];
		_chatPhotos = [NSMutableDictionary dictionary];
		_chatRequested = [NSMutableSet set];
	}
	return self;
}

- (void)postChangedSource:(TGAvatarRowImage *)source {
	[[NSNotificationCenter defaultCenter] postNotificationName:TGTableRowImageSourceDidChangeNotification object:source];
}

- (UIImage *)avatarForChatId:(int64_t)chatId name:(NSString *)name {
	NSString *initials = name.length ? TGSafeFirstCharacter(name).uppercaseString : @"#";
	UIImage *placeholder = [TGIcons avatarWithInitials:initials size:kContactAvatar colourId:chatId];
	NSNumber *key = [NSNumber numberWithLongLong:chatId];
	UIImage *cached = self.chatPhotos[key];
	if (cached)
		return cached;
	if ([self.chatRequested containsObject:key])
		return placeholder;

	[self.chatRequested addObject:key];
	__weak typeof(self) weakSelf = self;
	void (^fetch)(NSNumber *) = ^(NSNumber *fileId) {
		TGTableAvatarLoader *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!fileId || fileId.longLongValue <= 0) {
			[strongSelf.chatRequested removeObject:key];
			return;
		}
		[TGFileDownloadService downloadFile:fileId.longLongValue completion:^(NSString *path) {
			TGTableAvatarLoader *downloadedSelf = weakSelf;
			if (!downloadedSelf)
				return;
			[downloadedSelf.chatRequested removeObject:key];
			if (!path.length)
				return;
			dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
				@autoreleasepool {
					UIImage *thumb = TGDecodeSquareThumbnail(path, kContactAvatar);
					dispatch_async(dispatch_get_main_queue(), ^{
						TGTableAvatarLoader *innerSelf = weakSelf;
						if (!innerSelf || !thumb)
							return;
						innerSelf.chatPhotos[key] = thumb;
						[innerSelf postChangedSource:[TGAvatarRowImage chatAvatarWithChatId:chatId]];
					});
				}
			});
		}];
	};

	NSNumber *fileId = [TGSettingsService photoFileIdForChatId:chatId];
	if (fileId.longLongValue > 0)
		fetch(fileId);
	else
		[TGSettingsService resolvePhotoFileIdForChatId:chatId completion:fetch];
	return placeholder;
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
					[innerSelf postChangedSource:[TGAvatarRowImage userAvatarWithUserId:userId]];
				});
			}
		});
	}];
	return placeholder;
}

- (BOOL)imageIsPlaceholderForUserId:(int64_t)userId {
	if (!userId)
		return YES;
	return self.photos[@(userId)] == nil;
}

- (BOOL)imageIsPlaceholderForChatId:(int64_t)chatId {
	return self.chatPhotos[@(chatId)] == nil;
}

@end
