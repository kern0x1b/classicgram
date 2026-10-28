#import "TGContactsViewControllerInternal.h"
#import "TGContactsService.h"
#import "TGFileDownloadService.h"
#import "TGImageDecode.h"
#import "TGUserStatusDerivation.h"

@implementation TGContactsViewController (Badges)

- (TGPeerBadges *)cachedBadgesForUserId:(NSNumber *)userId {
	return userId ? self.badges[userId] : nil;
}

- (TGEmojiBadge *)cachedEmojiStatusForUserId:(NSNumber *)userId {
	id icon = userId ? self.emojiStatusIcons[userId] : nil;
	return [icon isKindOfClass:TGEmojiBadge.class] ? icon : nil;
}

- (UIImage *)cachedEmojiStatusImageForIcon:(TGEmojiBadge *)icon {
	NSNumber *fileId = [self fileIdForEmojiStatusIcon:icon];
	return fileId ? [self.emojiStatusImages objectForKey:fileId] : nil;
}

- (void)loadBadgesForUser:(NSDictionary *)u {
	NSNumber *userId = [u[@"id"] isKindOfClass:NSNumber.class] ? u[@"id"] : nil;
	if (!userId || self.badges[userId] || [self.badgesRequested containsObject:userId])
		return;
	[self.badgesRequested addObject:userId];

	__weak typeof(self) weakSelf = self;
	[TGContactsService badgesForUser:userId.longLongValue
						  completion:^(TGPeerBadges *badges) {
							  TGContactsViewController *strongSelf = weakSelf;
							  if (!strongSelf)
								  return;
							  strongSelf.badges[userId] = badges;
							  if (badges.isPremium)
								  [strongSelf loadEmojiStatusForUser:u];
							  [strongSelf reloadTableSoon];
						  }];
}

- (void)loadEmojiStatusForUser:(NSDictionary *)u {
	NSNumber *userId = [u[@"id"] isKindOfClass:NSNumber.class] ? u[@"id"] : nil;
	if (!userId || self.emojiStatusIcons[userId] || [self.emojiStatusIconsRequested containsObject:userId])
		return;
	[self.emojiStatusIconsRequested addObject:userId];

	__weak typeof(self) weakSelf = self;
	[TGContactsService emojiStatusForUser:userId.longLongValue
							   completion:^(TGEmojiBadge *icon) {
								   TGContactsViewController *strongSelf = weakSelf;
								   if (!strongSelf)
									   return;
								   strongSelf.emojiStatusIcons[userId] = icon ?: NSNull.null;
								   if (icon)
									   [strongSelf loadEmojiStatusImageForIcon:icon];
								   [strongSelf reloadTableSoon];
							   }];
}

- (void)loadEmojiStatusImageForIcon:(TGEmojiBadge *)icon {
	NSNumber *fileId = [self fileIdForEmojiStatusIcon:icon];
	if (!fileId || [self.emojiStatusImages objectForKey:fileId] || [self.emojiStatusImagesRequested containsObject:fileId])
		return;
	[self.emojiStatusImagesRequested addObject:fileId];

	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService downloadFile:fileId.longLongValue completion:^(NSString *path) {
		if (!path.length)
			return;
		dispatch_async(TGImageDecodeQueue(), ^{
			UIImage *thumb = TGDecodeSquareThumbnail(path, kContactBadgeSide);
			dispatch_async(dispatch_get_main_queue(), ^{
				TGContactsViewController *strongSelf = weakSelf;
				if (!strongSelf || !thumb)
					return;
				[strongSelf.emojiStatusImages setObject:thumb forKey:fileId cost:TGContactPhotoCost(thumb)];
				[strongSelf reloadTableSoon];
			});
		});
	}];
}

- (NSNumber *)fileIdForEmojiStatusIcon:(TGEmojiBadge *)icon {
	int64_t fileId = icon.thumbFileId ?: icon.stickerFileId;
	return fileId ? @(fileId) : nil;
}

@end
