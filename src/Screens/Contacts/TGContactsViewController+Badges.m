#import "TDLib.h"
#import "TGContactsViewControllerInternal.h"
#import "TGContactsService.h"
#import "TGFileDownloadService.h"
#import "TGImageDecode.h"
#import "TGStickerDerivation.h"
#import "TGUserStatusDerivation.h"

@implementation TGContactsViewController (Badges)

- (TGPeerBadges *)cachedBadgesForUserId:(NSNumber *)userId {
	return userId ? self.badges[userId] : nil;
}

- (TDSticker *)cachedEmojiStatusStickerForUserId:(NSNumber *)userId {
	id sticker = userId ? self.emojiStatusIcons[userId] : nil;
	return [sticker isKindOfClass:TDSticker.class] ? sticker : nil;
}

- (UIImage *)cachedEmojiStatusImageForSticker:(TDSticker *)sticker {
	NSNumber *fileId = [self fileIdForEmojiStatusSticker:sticker];
	return fileId ? [self.emojiStatusImages objectForKey:fileId] : nil;
}

- (void)loadBadgesForUser:(TDUser *)u {
	NSNumber *userId = @(u.identifier);
	if (self.badges[userId] || [self.badgesRequested containsObject:userId])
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

- (void)loadEmojiStatusForUser:(TDUser *)u {
	NSNumber *userId = @(u.identifier);
	if (self.emojiStatusIcons[userId] || [self.emojiStatusIconsRequested containsObject:userId])
		return;
	[self.emojiStatusIconsRequested addObject:userId];

	__weak typeof(self) weakSelf = self;
	[TGContactsService emojiStatusForUser:userId.longLongValue
							   completion:^(TDEmojiStatus *status, TDSticker *sticker, TDError *error) {
								   TGContactsViewController *strongSelf = weakSelf;
								   if (!strongSelf)
									   return;
								   if (error != nil) {
									   [strongSelf.emojiStatusIconsRequested removeObject:userId];
									   return;
								   }
								   strongSelf.emojiStatusIcons[userId] = sticker ?: NSNull.null;
								   if (sticker)
									   [strongSelf loadEmojiStatusImageForSticker:sticker];
								   [strongSelf reloadTableSoon];
							   }];
}

- (void)loadEmojiStatusImageForSticker:(TDSticker *)sticker {
	NSNumber *fileId = [self fileIdForEmojiStatusSticker:sticker];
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

- (NSNumber *)fileIdForEmojiStatusSticker:(TDSticker *)sticker {
	int64_t fileId = TGStickerPreviewFileId(sticker);
	return fileId ? @(fileId) : nil;
}

@end
