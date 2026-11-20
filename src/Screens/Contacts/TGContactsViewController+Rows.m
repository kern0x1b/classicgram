#import "TDError.h"
#import "TDUser.h"
#import "TGContactsViewControllerInternal.h"
#import "TGContactRowData.h"
#import "TGChatViewController.h"
#import "TGContactsService.h"
#import "TGIcons.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGStringTruncation.h"
#import "TGTheme.h"

@implementation TGContactsViewController (Rows)

- (TGContactRowData *)contactRowDataForUser:(TDUser *)u {
	TGContactRowData *data = [[TGContactRowData alloc] init];
	data.user = u;
	data.userId = u.identifier;
	NSNumber *userId = @(u.identifier);
	NSString *first = u.firstName;
	NSString *last = u.lastName;

	NSString *primary = self.displayFirstNameFirst ? first : last;
	NSString *secondary = self.displayFirstNameFirst ? last : first;
	if (primary.length && secondary.length) {
		data.primaryName = primary;
		data.secondaryName = secondary;
		data.primaryBold = (self.displayFirstNameFirst == self.sortByFirstName);
	} else {
		data.primaryName = primary.length ? primary : (secondary.length ? secondary : TGContactName(u));
		data.primaryBold = YES;
	}

	TGPeerBadges *badges = [self cachedBadgesForUserId:userId];
	BOOL flagged = badges.isScam || badges.isFake;
	NSString *phone = u.phoneNumber;
	TGUserPresence *presence = [TGUserPresence presenceForStatus:u.status];
	NSString *subtitle = self.pickerMode
		? (phone.length ? [NSString stringWithFormat:@"+%@", phone] : @"")
		: (presence.text);
	data.subtitleOnline = presence.isOnline && !self.pickerMode;
	data.subtitleFlagged = flagged && !self.pickerMode;
	if (data.subtitleFlagged) {
		NSString *mark = badges.isScam
			? TGStr_Message_ScamAccount().uppercaseString
			: TGStr_Message_FakeAccount().uppercaseString;
		subtitle = subtitle.length ? [NSString stringWithFormat:@"%@ · %@", mark, subtitle] : mark;
	}
	data.subtitle = subtitle;

	data.verified = badges.isVerified;
	data.closeFriend = !self.pickerMode && [self isCloseFriend:u];
	if (badges.isPremium) {
		TDSticker *emojiStatus = [self cachedEmojiStatusStickerForUserId:userId];
		UIImage *statusImage = emojiStatus ? [self cachedEmojiStatusImageForSticker:emojiStatus] : nil;
		data.premiumImage = statusImage ?: TGContactsScaledImage(@"tgpremiumicon.png", kContactBadgeSide);
	}

	NSNumber *fileId = TGContactPhotoFileId(u);
	data.photoFileId = fileId;
	UIImage *photo = fileId ? [self.photos objectForKey:fileId] : nil;
	data.avatar = photo ?: [self initialsAvatarForUser:u];
	return data;
}

- (UIImage *)initialsAvatarForUser:(TDUser *)u {
	NSString *name = TGContactName(u);
	NSString *initials = name.length ? TGSafeFirstCharacter(name).uppercaseString : @"?";
	int64_t colourId = u.identifier;
	NSString *key = [NSString stringWithFormat:@"%@|%lld", initials, colourId];
	UIImage *cached = [self.initialsAvatars objectForKey:key];
	if (cached)
		return cached;
	UIImage *avatar = [TGIcons avatarWithInitials:initials size:kContactAvatar colourId:colourId];
	if (avatar)
		[self.initialsAvatars setObject:avatar forKey:key];
	return avatar;
}

- (void)openContactUser:(TDUser *)u {
	[self.view endEditing:YES];
	int64_t userId = u.identifier;
	NSString *name = TGContactName(u);
	if (self.onUserPicked) {
		self.onUserPicked(userId, name);
		return;
	}
	__weak typeof(self) weakSelf = self;
	[TGContactsService privateChatWithUser:userId completion:^(int64_t chatId, TDError *error) {
		TGContactsViewController *strongSelf = weakSelf;
		if (!strongSelf || chatId == 0)
			return;
		TGChatViewController *vc = [[TGChatViewController alloc] init];
		vc.chatId = chatId;
		vc.chatTitle = name;
		[strongSelf openTarget:vc];
	}];
}

@end
