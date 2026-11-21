#ifdef TG_DEMO
#import "TGDemoSupport.h"
#endif
#import "TDError.h"
#import "TDLib.h"
#import "TGProfileViewController.h"
#import "TGProfileViewControllerInternal.h"
#import "TGProfileDetailRowHeight.h"
#import "TGTableSection.h"
#import "TGProfilePermissionsController.h"
#import "TGProfileStatisticsController.h"
#import "TGProfileBoostsViewController.h"
#import "TGProfileCommonGroupsController.h"
#import "TGProfileLinkJoinsController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGContactsService.h"
#import "TGProfileSectionMetrics.h"
#import "TGUserDisplayNameStore.h"
#import "TGClient.h"
#import "TGClient+ChatState.h"
#import "TGFileDownloadService.h"
#import "TGSettingsService.h"
#import "TGWebLinkService.h"
#import "TGWebViewController.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGPopupMenu.h"
#import "TGActionSheet.h"
#import "TGForwardPicker.h"
#import "UIView+SafeTint.h"
#import "TGImageDecode.h"
#import "TGQRCodeViewController.h"
#import "TGCollectibleInfoViewController.h"
#import "TGMediaViewController.h"
#import "TGStarsViewController.h"
#import "TGLazyFramework.h"
#import <AVFoundation/AVFoundation.h>
#import <ImageIO/ImageIO.h>
#import <QuartzCore/QuartzCore.h>
#import <CoreText/CoreText.h>
#import "TGEmoji.h"
#import "TGDateLabel.h"
#import "TGDateUtils.h"
#import "TGAlertView.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGHexColour.h"

@implementation TGProfileViewController (Table)

- (void)tableView:(UITableView *)tableView willDisplayCell:(UITableViewCell *)cell
	forRowAtIndexPath:(NSIndexPath *)indexPath {
	[super tableView:tableView willDisplayCell:cell forRowAtIndexPath:indexPath];
	TGTableSection *section = self.screen.sections[indexPath.section];
	if ([section.identifier isEqualToString:@"details"] || [section.identifier isEqualToString:@"manage"])
		[self adoptGroupedInsetFromCell:cell inTable:tableView];
}

- (void)adoptGroupedInsetFromCell:(UITableViewCell *)cell inTable:(UITableView *)tableView {
	CGFloat width = tableView.bounds.size.width;
	if (width < 1)
		return;
	CGFloat inset = cell.frame.origin.x;
	if (inset < 1) {
		CGFloat content = cell.contentView.bounds.size.width;
		if (content < 1)
			return;
		inset = MAX(0, floor((width - content) / 2) - 1);
	}
	if (inset < 0 || fabs(inset - self.groupedInset) < 0.5f)
		return;
	self.groupedInset = inset;
	[self layoutHeaderForInset:inset];
	__weak typeof(self) weakSelf = self;
	dispatch_async(dispatch_get_main_queue(), ^{
		[weakSelf refreshScreen];
	});
}

- (void)layoutHeaderForInset:(CGFloat)inset {
	if (!self.avatarView)
		return;
	CGRect avatar = self.avatarView.frame;
	avatar.origin.x = inset;
	self.avatarView.frame = avatar;
	self.avatarOverlayView.frame = avatar;

	CGFloat width = self.tableView.bounds.size.width;
	CGFloat labelLeft = inset + kProfileAvatarSide + [self headerNameGap];
	CGFloat available = MAX(40, width - labelLeft - inset);
	CGRect name = self.nameLabel.frame;
	name.origin.x = labelLeft;
	name.size.width = available;
	self.nameLabel.frame = name;
	self.statusLabel.frame = [self headerStatusFrameForLeft:labelLeft width:available];
	[self layoutNameBadge];
}

- (NSString *)detailGiftValueAtIndex:(NSInteger)giftIndex {
	TDReceivedGift *received = giftIndex < (NSInteger)self.gifts.count ? self.gifts[giftIndex] : nil;
	if (!received)
		return TGStr_Attachment_Gift();
	BOOL isUnique = received.gift.kind == TDSentGiftKindSentGiftUpgraded;
	TDUpgradedGift *upgraded = isUnique ? ((TDSentGiftUpgraded *)received.gift).gift : nil;
	NSString *giftTitle = TGProfileText(isUnique ? (upgraded.title ?: TGStr_GiftLink_Gift()) : TGStr_GiftLink_Gift());
	if (giftTitle && isUnique) {
		NSString *currency = upgraded.valueCurrency;
		long long valueAmount = upgraded.valueAmount;
		return (currency.length && valueAmount > 0)
			? [NSString stringWithFormat:@"%@ - %.2f %@", giftTitle, valueAmount / 100.0, currency]
			: giftTitle;
	}
	NSInteger starCount = isUnique ? 0 : ((TDSentGiftRegular *)received.gift).gift.starCount;
	if (giftTitle && starCount > 0)
		return [NSString stringWithFormat:@"%@ - %@", giftTitle,
			TGStr_Premium_Gift_Stars(starCount)];
	return giftTitle ?: TGStr_Attachment_Gift();
}

- (void)openGiftsPageOpeningCatalogue:(BOOL)catalogue {
	if (!self.navigationController)
		return;
	TGStarsViewController *stars = [[TGStarsViewController alloc] init];
	stars.opensGiftCatalogue = catalogue;
	[self.navigationController pushViewController:stars animated:YES];
}

- (void)openSharedMedia {
	if (!self.chatId || !self.navigationController)
		return;
	TGMediaViewController *media =
		[[TGMediaViewController alloc] initWithChatId:self.chatId];
	media.topicId = self.threadId;
	media.chatTitle = TGProfileText(self.name);
	[self.navigationController pushViewController:media animated:YES];
}

- (void)deleteContactTapped {
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:nil
					  delegate:self
				   otherTitles:@[ TGStr_UserInfo_DeleteContact() ]
			  destructiveIndex:0
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 82;
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1) inView:self.view];
}

- (void)deleteContactConfirmed {
	if (!self.userId)
		return;
	NSString *name = TGProfileText(self.name);
	__weak typeof(self) weakSelf = self;
	[TGContactsService removeContacts:@[ @(self.userId) ] completion:^(TDError *error) {
		TGProfileViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			[strongSelf showToast:TGStr_Toast_CouldNotDeleteContact()];
			return;
		}
		strongSelf.contact = NO;
		[strongSelf rebuildDetailRows];
		[strongSelf showToast:TGStr_Conversation_DeletedFromContacts(name.length ? name : TGStr_User_DeletedAccount())];
		[strongSelf.navigationController popViewControllerAnimated:YES];
	}];
}

- (void)showUsernameCode:(NSString *)value {
	NSString *username = [value hasPrefix:@"@"] ? [value substringFromIndex:1] : value;
	if (!username.length || !self.navigationController)
		return;
	NSString *caption = TGStr_Profile_ScanCodeToOpenFormat(username);
	__weak typeof(self) weakSelf = self;
	[TGWebLinkService publicLinkForUsername:username completion:^(NSString *link, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf || !strongSelf.navigationController)
			return;
		NSString *resolvedLink = link.length ? link : [@"https://t.me/" stringByAppendingString:username];
		TGQRCodeViewController *code = [[TGQRCodeViewController alloc]
			initWithLink:resolvedLink
				 caption:caption];
		[strongSelf.navigationController pushViewController:code animated:YES];
	}];
}

- (void)dialPhoneNumber {
	NSString *phone = self.phoneNumber;
	if (!phone.length)
		return;
	NSMutableString *digits = [NSMutableString string];
	for (NSInteger i = 0; i < phone.length; i++) {
		unichar c = [phone characterAtIndex:i];
		if ((c >= '0' && c <= '9') || (c == '+' && digits.length == 0))
			[digits appendFormat:@"%C", c];
	}
	if (!digits.length)
		return;
	UIApplication *application = [UIApplication sharedApplication];
	NSString *scheme = @"tel:";
	if (![application canOpenURL:[NSURL URLWithString:@"tel://"]])
		scheme = @"facetime:";
	NSURL *url = [NSURL URLWithString:[scheme stringByAppendingString:digits]];
#ifdef TG_DEMO
	if (url)
		TGDemoRefuseOutwardAction();
#else
	if (url)
		[application openURL:url];
#endif
}

- (void)showCollectibleInfoForUsername:(NSString *)username {
	if (!username.length || !self.navigationController)
		return;
	TGCollectibleInfoViewController *info = [[TGCollectibleInfoViewController alloc]
		initWithUsername:username];
	[self.navigationController pushViewController:info animated:YES];
}

- (void)openMember:(NSDictionary *)member {
	int64_t userId = TGProfileInt64(member[@"id"]);
	if (!userId || userId == self.userId)
		return;
	NSString *storedName = TGProfileText([TGUserDisplayNameStore nameForUserId:userId]);
	NSString *name = TGProfileText(member[@"name"]) ?: storedName;
	UINavigationController *navigation = self.navigationController;
	if (!navigation)
		return;
	[TGContactsService privateChatWithUser:userId completion:^(int64_t chatId, TDError *error) {
		[TGProfileViewController showProfileForChatId:chatId
											   userId:userId
												title:name.length ? name : TGStr_User_DeletedAccount()
										 inNavigation:navigation];
	}];
}

- (NSString *)fragmentOfBio:(NSString *)text entity:(TDTextEntity *)entity {
	NSInteger offset = entity.offset;
	NSInteger length = entity.length;
	if (offset < 0 || length <= 0 || offset + length > (NSInteger)text.length)
		return @"";
	return [text substringWithRange:NSMakeRange((NSUInteger)offset, (NSUInteger)length)];
}

- (void)openBioMentionName:(int64_t)userId {
	if (userId <= 0 || userId == self.userId)
		return;
	UINavigationController *navigation = self.navigationController;
	if (!navigation)
		return;
	NSString *name = [TGContactsService nameForUserId:userId];
	[TGContactsService privateChatWithUser:userId completion:^(int64_t chatId, TDError *error) {
		if (!chatId)
			return;
		[TGProfileViewController showProfileForChatId:chatId
											   userId:userId
												title:name.length ? name : TGStr_User_DeletedAccount()
										 inNavigation:navigation];
	}];
}

- (void)openBioMentionUsername:(NSString *)username {
	if (!username.length)
		return;
	__weak typeof(self) weakSelf = self;
	[TGWebLinkService publicLinkForUsername:username completion:^(NSString *link, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		if (strongSelf && link.length)
			[TGWebViewController openURLString:link fromViewController:strongSelf];
	}];
}

- (void)openBioEntityIfAny {
	NSString *text = self.profileBio;
	for (TDTextEntity *entity in self.profileBioEntities) {
		if (![entity isKindOfClass:TDTextEntity.class])
			continue;
		TDTextEntityType *type = entity.type;
		TDTextEntityTypeKind kind = type.kind;
		if (kind == TDTextEntityTypeKindTextEntityTypeUrl) {
			NSString *fragment = [self fragmentOfBio:text entity:entity];
			if (fragment.length) {
				[TGWebViewController openURLString:fragment fromViewController:self];
				return;
			}
		} else if (kind == TDTextEntityTypeKindTextEntityTypeTextUrl) {
			NSString *url = ((TDTextEntityTypeTextUrl *)type).url;
			if (url.length) {
				[TGWebViewController openURLString:url fromViewController:self];
				return;
			}
		} else if (kind == TDTextEntityTypeKindTextEntityTypeMention) {
			NSString *fragment = [self fragmentOfBio:text entity:entity];
			if (fragment.length > 1) {
				[self openBioMentionUsername:[fragment substringFromIndex:1]];
				return;
			}
		} else if (kind == TDTextEntityTypeKindTextEntityTypeMentionName) {
			[self openBioMentionName:((TDTextEntityTypeMentionName *)type).userId];
			return;
		}
	}
}

@end
