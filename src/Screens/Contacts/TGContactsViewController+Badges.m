#import "TGContactsViewControllerInternal.h"
#import "TGContactsService.h"
#import "TGFileDownloadService.h"
#import "TGImageDecode.h"

@implementation TGContactsViewController (Badges)

- (NSDictionary *)cachedBadgesForUserId:(NSNumber *)userId {
	return userId ? self.badges[userId] : nil;
}

- (NSDictionary *)cachedEmojiStatusForUserId:(NSNumber *)userId {
	return userId ? self.emojiStatusIcons[userId] : nil;
}

- (UIImage *)cachedEmojiStatusImageForIcon:(NSDictionary *)icon {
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
						  completion:^(NSDictionary *badges) {
							  TGContactsViewController *strongSelf = weakSelf;
							  if (!strongSelf)
								  return;
							  NSDictionary *stored = [badges isKindOfClass:NSDictionary.class] ? badges : @{};
							  strongSelf.badges[userId] = stored;
							  if ([stored[@"isPremium"] boolValue])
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
							   completion:^(NSDictionary *status) {
								   TGContactsViewController *strongSelf = weakSelf;
								   if (!strongSelf)
									   return;
								   NSDictionary *icon = [status isKindOfClass:NSDictionary.class] ? status : @{};
								   strongSelf.emojiStatusIcons[userId] = icon;
								   if (icon.count)
									   [strongSelf loadEmojiStatusImageForIcon:icon];
								   [strongSelf reloadTableSoon];
							   }];
}

- (void)loadEmojiStatusImageForIcon:(NSDictionary *)icon {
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

- (NSNumber *)fileIdForEmojiStatusIcon:(NSDictionary *)icon {
	NSNumber *thumb = [icon[@"thumbFileId"] isKindOfClass:NSNumber.class] ? icon[@"thumbFileId"] : nil;
	if (thumb)
		return thumb;
	return [icon[@"stickerFileId"] isKindOfClass:NSNumber.class] ? icon[@"stickerFileId"] : nil;
}

@end
