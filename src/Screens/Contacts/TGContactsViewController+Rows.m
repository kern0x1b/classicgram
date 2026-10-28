#import "TDError.h"
#import "TGContactsViewControllerInternal.h"
#import "TGContactRowData.h"
#import "TGContactActionData.h"
#import "TGTableRow.h"
#import "TGChatViewController.h"
#import "TGContactsService.h"
#import "TGIcons.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGStringTruncation.h"
#import "TGTheme.h"

@implementation TGContactsViewController (Rows)

- (NSArray *)contactRowsForUsers:(NSArray *)users {
	NSMutableArray *rows = [NSMutableArray arrayWithCapacity:users.count];
	for (NSDictionary *u in users)
		[rows addObject:[self contactRowForUser:u]];
	return rows;
}

- (TGTableRow *)contactRowForUser:(NSDictionary *)u {
	NSString *identifier = [NSString stringWithFormat:@"user.%lld", [u[@"id"] longLongValue]];
	TGTableRow *row = [TGTableRow componentRowWithIdentifier:identifier
													  height:kContactRowHeight
														data:[self contactRowDataForUser:u]];
	__weak typeof(self) weakSelf = self;
	row.action = ^{
		[weakSelf openContactUser:u];
	};
	row.displayAction = ^{
		[weakSelf loadBadgesForUser:u];
		[weakSelf requestPhotoForUser:u];
	};
	row.endDisplayAction = ^{
		[weakSelf releasePhotoForUser:u];
	};
	if (!self.pickerMode) {
		row.longPressAction = ^{
			[weakSelf showActionsForUser:u];
		};
		row.removeAction = ^{
			[weakSelf deleteContact:u];
		};
		row.removeTitle = TGStr_Common_Delete();
	}
	return row;
}

- (TGContactRowData *)contactRowDataForUser:(NSDictionary *)u {
	TGContactRowData *data = [[TGContactRowData alloc] init];
	data.user = u;
	data.userId = [u[@"id"] longLongValue];
	NSNumber *userId = [u[@"id"] isKindOfClass:NSNumber.class] ? u[@"id"] : nil;
	NSString *first = [u[@"first_name"] isKindOfClass:NSString.class] ? u[@"first_name"] : @"";
	NSString *last = [u[@"last_name"] isKindOfClass:NSString.class] ? u[@"last_name"] : @"";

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

	NSDictionary *badges = [self cachedBadgesForUserId:userId];
	BOOL flagged = [badges[@"isScam"] boolValue] || [badges[@"isFake"] boolValue];
	NSString *phone = TGContactString(u, @"phone");
	NSString *subtitle = self.pickerMode
		? (phone.length ? [NSString stringWithFormat:@"+%@", phone] : @"")
		: TGContactString(u, @"statusText");
	data.subtitleOnline = [u[@"isOnline"] boolValue] && !self.pickerMode;
	data.subtitleFlagged = flagged && !self.pickerMode;
	if (data.subtitleFlagged) {
		NSString *mark = [badges[@"isScam"] boolValue]
			? TGStr_Message_ScamAccount().uppercaseString
			: TGStr_Message_FakeAccount().uppercaseString;
		subtitle = subtitle.length ? [NSString stringWithFormat:@"%@ · %@", mark, subtitle] : mark;
	}
	data.subtitle = subtitle;

	data.verified = [badges[@"isVerified"] boolValue];
	data.closeFriend = !self.pickerMode && [self isCloseFriend:u];
	if ([badges[@"isPremium"] boolValue]) {
		NSDictionary *emojiStatus = [self cachedEmojiStatusForUserId:userId];
		UIImage *statusImage = emojiStatus.count ? [self cachedEmojiStatusImageForIcon:emojiStatus] : nil;
		data.premiumImage = statusImage ?: TGContactsScaledImage(@"tgpremiumicon.png", kContactBadgeSide);
	}

	NSNumber *fileId = [u[@"photoFileId"] isKindOfClass:NSNumber.class] ? u[@"photoFileId"] : nil;
	data.photoFileId = fileId;
	UIImage *photo = fileId ? [self.photos objectForKey:fileId] : nil;
	data.avatar = photo ?: [self initialsAvatarForUser:u];
	return data;
}

- (UIImage *)initialsAvatarForUser:(NSDictionary *)u {
	NSString *name = TGContactName(u);
	NSString *initials = name.length ? TGSafeFirstCharacter(name).uppercaseString : @"?";
	int64_t colourId = [u[@"id"] longLongValue];
	NSString *key = [NSString stringWithFormat:@"%@|%lld", initials, colourId];
	UIImage *cached = [self.initialsAvatars objectForKey:key];
	if (cached)
		return cached;
	UIImage *avatar = [TGIcons avatarWithInitials:initials size:kContactAvatar colourId:colourId];
	if (avatar)
		[self.initialsAvatars setObject:avatar forKey:key];
	return avatar;
}

- (TGTableRow *)actionRowForIdentifier:(NSString *)identifier {
	NSString *title = nil;
	NSString *icon = nil;
	CGPoint origin = CGPointMake(13, 12);
	if ([identifier isEqualToString:TGContactActionInvite]) {
		title = TGStr_Contacts_InviteFriends();
		icon = @"ListIconInvite";
	} else if ([identifier isEqualToString:TGContactActionNewGroup]) {
		title = TGStr_Compose_NewGroup();
		icon = @"ListIconFriends";
		origin = CGPointMake(10, 12);
	} else if ([identifier isEqualToString:TGContactActionNewChannel]) {
		title = TGStr_Compose_NewChannel();
		icon = @"ListIconFriends";
		origin = CGPointMake(10, 12);
	} else {
		title = TGStr_Contacts_QrCode_MyCode();
		icon = @"ListIconInvite";
	}
	TGContactActionData *data = [TGContactActionData dataWithTitle:title iconName:icon iconOrigin:origin];
	TGTableRow *row = [TGTableRow componentRowWithIdentifier:[@"action." stringByAppendingString:identifier]
													  height:kContactActionRowHeight
														data:data];
	__weak typeof(self) weakSelf = self;
	row.action = ^{
		[weakSelf runActionForIdentifier:identifier];
	};
	return row;
}

- (void)runActionForIdentifier:(NSString *)identifier {
	if ([identifier isEqualToString:TGContactActionInvite])
		[self inviteFriendsTapped];
	else if ([identifier isEqualToString:TGContactActionNewGroup])
		[self newGroupTapped];
	else if ([identifier isEqualToString:TGContactActionNewChannel])
		[self newChannelTapped];
	else
		[self contactLinkTapped];
}

- (void)openContactUser:(NSDictionary *)u {
	[self.view endEditing:YES];
	int64_t userId = [u[@"id"] longLongValue];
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
