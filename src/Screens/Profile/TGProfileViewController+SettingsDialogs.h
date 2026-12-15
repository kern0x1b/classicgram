#import <UIKit/UIKit.h>

#import "TGProfileViewController.h"

@interface TGProfileViewController (SettingsDialogs)

- (void)showUnrestrictBoostActions;

- (void)showChannelMainProfileTabActions;

- (void)promptForChatTitle;

- (void)showChatPhotoActions;

- (void)promptForChatDescription;

- (void)promptForStickerSet;

- (void)confirmUpgradeToSupergroup;

- (void)confirmConvertToBroadcast;

- (void)confirmForumModeChange;

- (void)showChatHistoryActions;

- (void)showSlowModeActions;

- (void)editNote;

@end
