#import "TGProfileViewControllerInternal.h"
#import "TGProfileListBridge.h"
#import "TDError.h"
#import "TDLib.h"
#import "TGNotificationCatalog.h"
#import "TGListBackground.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient.h"
#import "TGClient+ChatState.h"
#import "TGStickerDerivation.h"
#import "TGUserStatusDerivation.h"
#import "TGContactsService.h"
#import "TGProfilePermissionsController.h"
#import "TGProfileStatisticsController.h"
#import "TGProfileBoostsViewController.h"
#import "TGProfileCommonGroupsController.h"
#import "TGProfileLinkJoinsController.h"
#import "TGProfileDetailItem.h"
#import "TGProfileDetailItemBuilder.h"
#import "TGProfileDetailRowData.h"
#import "TGProfileDetailRowHeight.h"
#import "TGProfileButtonsRowData.h"
#import "TGProfileSectionMetrics.h"
#import "TGProfileStyle.h"
#import "TGTableScreen.h"
#import "TGUserDisplayNameStore.h"
#import "TGProfileService.h"
#import "TGStoryService.h"
#import "TGContactsService.h"
#import "TGFlattenContacts.h"
#import "TGFileDownloadService.h"
#import "TGSettingsService.h"
#import "TGChatService.h"
#import "TGTheme.h"
#import "TGLottieView.h"
#import "TGIcons.h"
#import "TGCallViewController.h"
#import "TGPopupMenu.h"
#import "TGActionSheet.h"
#import "TGForwardPicker.h"
#import "UIView+SafeTint.h"
#import "TGImageDecode.h"
#import "TGChatViewController.h"
#import "TGLazyFramework.h"
#import "TGEmoji.h"
#import "TGDateLabel.h"
#import "TGDateUtils.h"
#import "TGAlertView.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGHexColour.h"
#import "TDAudio.h"
#import "TDFile.h"
#import <AVFoundation/AVFoundation.h>
#import <AddressBook/AddressBook.h>
#import <ImageIO/ImageIO.h>
#import <QuartzCore/QuartzCore.h>
#import <CoreText/CoreText.h>
#import "TGProfileViewControllerListCategories.h"

@implementation TGProfileViewController (Sections)

- (BOOL)isFirstSection:(NSString *)kind {
	if (self.canPostStory)
		return [kind isEqualToString:@"story"];
	return [kind isEqualToString:@"details"];
}

- (NSInteger)sectionHeaderHeightForKind:(NSString *)kind first:(BOOL)first empty:(BOOL)empty hasDetails:(BOOL)hasDetails {
	BOOL group = [self isGroupProfile];
	BOOL secret = self.chatId != 0 && [TGContactsService isSecretChat:self.chatId];
	return (NSInteger)TGProfileSectionHeaderHeight(kind, first, group, secret, empty, hasDetails);
}

- (double)sectionFooterHeightForKind:(NSString *)kind empty:(BOOL)empty {
	if (empty)
		return 0;
	if ([self isGroupProfile])
		return 1;
	if ([kind isEqualToString:@"details"])
		return 0;
	return 1 + ([UIScreen mainScreen].scale > 1.5f ? 0.5f : 1.0f);
}

- (NSInteger)storyHeader {
	return [self sectionHeaderHeightForKind:@"story" first:[self isFirstSection:@"story"] empty:NO hasDetails:self.details.count > 0];
}
- (double)storyFooter { return [self sectionFooterHeightForKind:@"story" empty:NO]; }
- (NSInteger)detailsHeader {
	return [self sectionHeaderHeightForKind:@"details" first:[self isFirstSection:@"details"] empty:(self.details.count == 0 && self.gifts.count == 0) hasDetails:self.details.count > 0];
}
- (double)detailsFooter { return [self sectionFooterHeightForKind:@"details" empty:(self.details.count == 0 && self.gifts.count == 0)]; }
- (NSInteger)actionsHeader {
	return [self sectionHeaderHeightForKind:@"actions" first:[self isFirstSection:@"actions"] empty:[self actionItems].count == 0 hasDetails:self.details.count > 0];
}
- (double)actionsFooter { return [self sectionFooterHeightForKind:@"actions" empty:[self actionItems].count == 0]; }
- (NSInteger)personalHeader {
	return [self sectionHeaderHeightForKind:@"personal" first:[self isFirstSection:@"personal"] empty:NO hasDetails:self.details.count > 0];
}
- (double)personalFooter { return [self sectionFooterHeightForKind:@"personal" empty:NO]; }
- (NSInteger)manageHeader {
	return [self sectionHeaderHeightForKind:@"manage" first:[self isFirstSection:@"manage"] empty:self.manageRows.count == 0 hasDetails:self.details.count > 0];
}
- (double)manageFooter { return [self sectionFooterHeightForKind:@"manage" empty:self.manageRows.count == 0]; }
- (NSInteger)membersHeader {
	return [self sectionHeaderHeightForKind:@"members" first:[self isFirstSection:@"members"] empty:self.members.count == 0 hasDetails:self.details.count > 0];
}
- (double)membersFooter { return [self sectionFooterHeightForKind:@"members" empty:self.members.count == 0]; }
- (NSInteger)mediaHeader {
	return [self sectionHeaderHeightForKind:@"media" first:[self isFirstSection:@"media"] empty:NO hasDetails:self.details.count > 0];
}
- (double)mediaFooter { return [self sectionFooterHeightForKind:@"media" empty:NO]; }
- (NSInteger)deleteHeader {
	return [self sectionHeaderHeightForKind:@"delete" first:[self isFirstSection:@"delete"] empty:NO hasDetails:self.details.count > 0];
}
- (double)deleteFooter { return [self sectionFooterHeightForKind:@"delete" empty:NO]; }

#pragma mark actions

@end
