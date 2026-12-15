#import "TDLib.h"
#import "TGGroupInfo.h"
#import "TGListBackground.h"
#import "TGBusinessOpenState.h"
#import "TGBusinessOpeningDay.h"
#import "TGProfileViewController.h"
#import "TGProfileViewControllerInternal.h"
#import "TGProfileButtonsCell.h"
#import "TGProfilePermissionsController.h"
#import "TGProfileStatisticsViewController.h"
#import "TGProfileBoostsViewController.h"
#import "TGProfileCommonGroupsController.h"
#import "TGProfileLinkJoinsController.h"
#import "TGSupergroupUsernamesViewController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGProfileService.h"
#import "TGContactsService.h"
#import "TGSecretChatService.h"
#import "TGFlattenContacts.h"
#import "TGFileDownloadService.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGPopupMenu.h"
#import "TGActionSheet.h"
#import "TGDirectMessagesViewController.h"
#import "TGDirectMessagesSettingsViewController.h"
#import "TGForwardPicker.h"
#import "UIView+SafeTint.h"
#import "TGImageDecode.h"
#import "TGGroupCallViewController.h"
#import "TGChatBackgroundViewController.h"
#import "TGChatThemeViewController.h"
#import "TGGroupMembersViewController.h"
#import "TGInviteLinksViewController.h"
#import "TGChatEventsViewController.h"
#import "TGChatViewController.h"
#import "TGContactsViewController.h"
#import "TGStoriesViewController.h"
#import "TGLazyFramework.h"
#import <AVFoundation/AVFoundation.h>
#import <AddressBook/AddressBook.h>
#import <ImageIO/ImageIO.h>
#import <QuartzCore/QuartzCore.h>
#import <CoreText/CoreText.h>
#import "TGEmoji.h"
#import "TGDateLabel.h"
#import "TGDateUtils.h"
#import "TGAlertView.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGImageRender.h"
#import "TGFriendlyError.h"
#import "TGProfileViewController+ProfileDetails.h"

static NSInteger TGProfileAdministratorCount(NSArray<TDChatMember *> *members) {
	NSInteger count = 0;
	for (TDChatMember *member in members) {
		TDChatMemberStatusKind kind = member.status.kind;
		if (kind == TDChatMemberStatusKindChatMemberStatusCreator || kind == TDChatMemberStatusKindChatMemberStatusAdministrator)
			count++;
	}
	return count;
}

@implementation TGProfileViewController (ProfileDetails)

- (void)loadDetails {
	if (self.chatId)
		self.muted = [TGProfileService isChatMuted:self.chatId];

	[self loadManagement];

	if (!self.userId && self.chatId) {
		[self loadGroupDetailRows];
		return;
	}

	if (!self.userId)
		return;

	[self loadUserDetailRows];
}

- (void)loadGroupDetailRows {
	__weak typeof(self) weakSelf = self;
	[TGProfileService membersAndProfileOfChat:self.chatId membersCompletion:^(NSArray *members, TDError *error) {
		weakSelf.members = error ? @[] : members;
		[weakSelf refreshScreen];
	} profileCompletion:^(TGGroupInfo *info, TDError *error) {
		if (error)
			return;
		NSString *about = nil;
		NSInteger memberCount = 0;
		NSInteger administratorCount = 0;
		TDChatInviteLink *invite = nil;
		if (info.supergroupFullInfo) {
			about = TGProfileText(info.supergroupFullInfo.descriptionValue);
			memberCount = info.supergroupFullInfo.memberCount;
			administratorCount = info.supergroupFullInfo.administratorCount;
			invite = info.supergroupFullInfo.inviteLink;
		} else if (info.basicGroupFullInfo) {
			about = TGProfileText(info.basicGroupFullInfo.descriptionValue);
			memberCount = info.basicGroupFullInfo.members.count;
			administratorCount = TGProfileAdministratorCount(info.basicGroupFullInfo.members);
			invite = info.basicGroupFullInfo.inviteLink;
		} else {
			return;
		}
		NSMutableArray *rows = [NSMutableArray array];
		weakSelf.chatDescription = about;
		if (about)
			[rows addObject:@[ @"about", about ]];
		if (memberCount > 0)
			[rows addObject:@[ @"members", [NSString stringWithFormat:@"%ld", (long)memberCount] ]];
		if (administratorCount > 0)
			[rows addObject:@[ @"admins", [NSString stringWithFormat:@"%ld", (long)administratorCount] ]];
		NSString *link = TGProfileText(invite.inviteLink);
		if (link) {
			weakSelf.primaryInviteLink = link;
			[rows addObject:@[ @"invite link", link ]];
		}
		weakSelf.details = rows;
		[weakSelf refreshScreen];
		[weakSelf rebuildManageRows];
	}];
}

- (void)loadUserDetailRows {
	__weak typeof(self) weakSelf = self;
	[TGProfileService userDetailsForUser:self.userId userCompletion:^(TDUser *user, TDError *error) {
		if (error)
			return;
		NSMutableArray *rows = [NSMutableArray array];
		[weakSelf appendPhoneRowTo:rows fromUser:user];
		weakSelf.firstName = TGProfileText(user.firstName);
		weakSelf.lastName = TGProfileText(user.lastName);
		weakSelf.contact = user.isContact || user.isMutualContact;
		[weakSelf applyFallbackNameFromUser];
		[weakSelf appendUsernameRowTo:rows fromUser:user];
		if (user.isPremium)
			[rows addObject:@[ @"subscription", TGStr_Premium_Title() ]];
		weakSelf.baseDetailRows = rows;
		[weakSelf rebuildDetailRows];
	} profileCompletion:^(TDUserFullInfo *info, TDError *error) {
		if (error)
			return;
		[weakSelf applyFullUserProfile:info];
	} noteCompletion:^(NSString *note, TDError *error) {
		weakSelf.noteLoaded = YES;
		weakSelf.profileNote = TGProfileText(note);
		[weakSelf rebuildDetailRows];
	} commonGroupsCompletion:^(NSArray *chats, TDError *error) {
		weakSelf.commonGroups = [chats isKindOfClass:[NSArray class]] ? chats : @[];
		weakSelf.commonGroupsLoaded = YES;
		[weakSelf rebuildDetailRows];
	} requestsIssued:^{
		[weakSelf loadContactFlags];
	}];
}

- (void)appendPhoneRowTo:(NSMutableArray *)rows fromUser:(TDUser *)user {
	NSString *phone = TGProfileText(user.phoneNumber);
	if (phone) {
		[rows addObject:@[ @"mobile", [@"+" stringByAppendingString:phone] ]];
		self.phoneNumber = phone;
	} else {
		[rows addObject:@[ @"mobile", TGStr_ContactInfo_PhoneNumberHidden(), @YES ]];
		self.phoneNumber = nil;
	}
}

- (void)applyFallbackNameFromUser {
	if (TGProfileText(self.name))
		return;
	NSMutableArray *parts = [NSMutableArray array];
	if (self.firstName)
		[parts addObject:self.firstName];
	if (self.lastName)
		[parts addObject:self.lastName];
	if (!parts.count)
		return;
	self.name = [parts componentsJoinedByString:@" "];
	[self refreshScreen];
}

- (void)appendUsernameRowTo:(NSMutableArray *)rows fromUser:(TDUser *)user {
	NSString *username = TGProfileText(user.usernames.activeUsernames.firstObject);
	if (username) {
		[rows addObject:@[ @"username", [@"@" stringByAppendingString:username] ]];
		self.usernameIsCollectible = [user.usernames.collectibleUsernames containsObject:username];
		self.collectibleUsername = self.usernameIsCollectible ? username : nil;
	}
}

- (void)loadFullUserProfile {
	__weak typeof(self) weakSelf = self;
	[TGProfileService userProfile:self.userId completion:^(TDUserFullInfo *info, TDError *error) {
		if (error)
			return;
		[weakSelf applyFullUserProfile:info];
	}];
}

- (void)applyFullUserProfile:(TDUserFullInfo *)info {
	self.profileBio = TGProfileText(info.bio.text);
	self.profileBioEntities = info.bio.entities;
	self.profileBirthdayText = TGProfileText(TGBirthdateText(info.birthdate));
	self.profileCommonGroupCount = info.groupInCommonCount;
	self.personalPhoto = info.personalPhoto != nil;
	self.canCall = info.canBeCalled;
	self.canVideoCall = info.supportsVideoCalls;
	self.businessHours = info.businessInfo.openingHours;
	self.fullProfileLoaded = YES;
	[self rebuildDetailRows];
}

- (NSString *)businessHoursText {
	if (!self.businessHours)
		return nil;
	NSArray<TGBusinessOpeningDay *> *days = [TGBusinessOpeningDay weekFromOpeningHours:self.businessHours];
	NSCalendar *calendar = [[NSCalendar alloc] initWithCalendarIdentifier:NSGregorianCalendar];
	NSString *zoneId = self.businessHours.timeZoneId;
	NSTimeZone *zone = zoneId.length ? [NSTimeZone timeZoneWithName:zoneId] : nil;
	if (zone)
		calendar.timeZone = zone;
	NSDateComponents *now = [calendar components:
			(NSWeekdayCalendarUnit | NSHourCalendarUnit | NSMinuteCalendarUnit)
										fromDate:[NSDate date]];
	NSInteger weekday = (now.weekday + 5) % 7;
	NSInteger minute = now.hour * 60 + now.minute;
	NSString *interval = TGBusinessDayIntervalText(days, weekday);
	if (!TGBusinessIsOpenAt(days, weekday, minute))
		return TGStr_BusinessHoursSetup_DayClosed();
	if (!interval.length)
		return TGStr_BusinessHours_Open24();
	return TGStr_BusinessHours_OpenNow(interval);
}

- (void)rebuildDetailRows {
	NSMutableArray *more = [(self.baseDetailRows) mutableCopy];
	NSString *businessText = [self businessHoursText];
	if (businessText.length)
		[more addObject:@[ @"chat", businessText ]];
	if (self.restrictionReason.length)
		[more insertObject:@[ @"restricted", self.restrictionReason ] atIndex:0];
	NSString *bio = self.profileBio;
	if (bio)
		[more insertObject:@[ @"about", bio ] atIndex:MIN((NSUInteger)2, more.count)];
	NSString *birthday = self.profileBirthdayText ?: self.birthdayDetail;
	if (birthday)
		[more addObject:@[ @"birthday", birthday ]];
	if (self.emojiStatusDetail.length)
		[more addObject:@[ @"status", self.emojiStatusDetail ]];
	if (self.contactRelation.length)
		[more addObject:@[ @"contact", self.contactRelation ]];
	if (self.noteLoaded && (self.contact || self.profileNote.length))
		[more addObject:@[ @"note", self.profileNote.length ? self.profileNote : TGStr_Profile_AddNote() ]];
	NSInteger common = self.commonGroupsLoaded
		? (NSInteger)self.commonGroups.count
		: (self.fullProfileLoaded ? self.profileCommonGroupCount : 0);
	if (common > 0)
		[more addObject:@[ @"groups in common",
			[NSString stringWithFormat:@"%ld", (long)common] ]];
	self.details = more;
	[self refreshScreen];
}

- (void)loadContactFlags {
	if (!self.userId)
		return;
	__weak typeof(self) weakSelf = self;
	[TGProfileService contactStateOfUser:self.userId completion:^(TDUser *user, TDError *error) {
		TGProfileViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			[[[TGAlertView alloc] initWithTitle:TGStr_Alert_Title_CouldNotLoadContact() message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()) cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil completionBlock:nil] show];
			return;
		}
		BOOL contact = user.isContact || user.isMutualContact;
		NSString *note = nil;
		if (user.isCloseFriend)
			note = TGStr_Profile_ContactCloseFriend();
		else if (user.isMutualContact)
			note = TGStr_Profile_ContactMutualContact();
		else if (user.isSupport)
			note = TGStr_Profile_ContactTelegramSupport();
		strongSelf.contact = contact;
		strongSelf.contactRelation = note;
		strongSelf.isBot = user.type.kind == TDUserTypeKindUserTypeBot;
		strongSelf.restrictionReason = user.restrictionInfo.restrictionReason;
		[strongSelf rebuildDetailRows];
	}];
}

- (void)loadMedia {
	__weak typeof(self) weakSelf = self;
	if (self.userId) {
		[TGProfileService giftsAndBlockedStateForUser:self.userId giftsCompletion:^(NSArray<TDReceivedGift *> *gifts, TDError *error) {
			weakSelf.gifts = gifts;
			[weakSelf refreshScreen];
		} blockedCompletion:^(BOOL blocked, TDError *error) {
			weakSelf.blocked = blocked;
		}];
	}

	if (!self.chatId) {
		self.photosLoaded = YES;
		self.filesLoaded = YES;
		[self refreshScreen];
		return;
	}

	[TGProfileService photoAndFileCountsInChat:self.chatId photoCountCompletion:^(NSInteger count) {
		weakSelf.photoCount = MAX((NSInteger)0, count);
		weakSelf.photosLoaded = YES;
		[weakSelf refreshScreen];
	} fileCountCompletion:^(NSInteger count) {
		weakSelf.fileCount = MAX((NSInteger)0, count);
		weakSelf.filesLoaded = YES;
		[weakSelf refreshScreen];
	}];
}

@end
