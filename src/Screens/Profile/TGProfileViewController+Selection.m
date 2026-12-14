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

@implementation TGProfileViewController (Selection)

- (void)selectDetailsModel:(NSDictionary *)model {
	[self anchorSheetToRowWithIdentifier:[NSString stringWithFormat:@"details_%@", model[@"key"]]];
	NSString *label = model[@"key"];
	if ([label hasPrefix:@"detail-"])
		label = [label substringFromIndex:[@"detail-" length]];
	if ([label isEqualToString:@"note"]) {
		[self editNote];
		return;
	}
	if ([label isEqualToString:@"about"]) {
		[self openBioEntityIfAny];
		return;
	}
	if ([label isEqualToString:@"groups in common"]) {
		[self openCommonGroups];
		return;
	}
	if ([label isEqualToString:@"invite link"]) {
		[self showInviteLinkActions];
		return;
	}
	if ([label isEqualToString:@"username"]) {
		if (self.usernameIsCollectible) {
			[self showCollectibleInfoForUsername:self.collectibleUsername];
			return;
		}
		[self showUsernameCode:model[@"detail"]];
		return;
	}
	if ([label isEqualToString:@"mobile"]) {
		[self dialPhoneNumber];
		return;
	}
	if ([label isEqualToString:@"song"]) {
		[self toggleSongPlayback];
		return;
	}
}

- (void)selectManageModel:(NSDictionary *)model {
	[self anchorSheetToRowWithIdentifier:[NSString stringWithFormat:@"manage_%@", model[@"key"]]];
	NSString *action = model[@"key"];
	if ([action hasPrefix:@"manage-"])
		action = [action substringFromIndex:[@"manage-" length]];
	[self openManageAction:action];
}

- (void)setManageModel:(NSDictionary *)model on:(BOOL)on {
	NSString *action = model[@"key"];
	if ([action hasPrefix:@"manage-"])
		action = [action substringFromIndex:[@"manage-" length]];
	if ([action isEqualToString:@"viewastopics"])
		[self applyViewAsTopics:on];
}

- (void)selectMembersModel:(NSDictionary *)model {
	NSNumber *userId = model[@"userId"];
	if (![userId isKindOfClass:[NSNumber class]] || [userId longLongValue] == 0)
		return;
	for (id member in self.members) {
		if (![member isKindOfClass:[NSDictionary class]])
			continue;
		if (TGProfileInt64(member[@"id"]) == [userId longLongValue]) {
			[self openMember:member];
			return;
		}
	}
}

- (void)openPersonal {
	[self openChatId:self.personalChatId title:self.personalChatTitle];
}

- (void)sharedMediaTapped {
	[self openSharedMedia];
}

- (void)notificationsChanged:(BOOL)value {
	[self setNotificationsOn:value];
}

- (void)deleteContact {
	[self anchorSheetToRowWithIdentifier:@"delete"];
	[self deleteContactTapped];
}

@end
