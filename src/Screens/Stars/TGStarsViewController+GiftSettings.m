#import "TGStarsViewController.h"
#import "TGFriendlyError.h"
#import "TGStarsViewControllerInternal.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDLib.h"
#import "TGStarsDerivation.h"
#import "TGStarsService.h"
#import "TGUpgradedGiftInfoViewController.h"
#import "TGForwardPicker.h"
#import "TGAlertView.h"
#import "TGActionSheet.h"
#import "TGTheme.h"
#import "TGIcons.h"
@implementation TGStarsViewController (GiftSettings)

- (void)configureGiftSettings:(TGStarsDetailViewController *)controller
					 settings:(TDGiftSettings *)settings {
	if (!settings) {
		controller.pairs = @[ @[ TGStr_Settings_Title(), TGStr_Gift_View_UnavailableTitle() ] ];
		controller.actions = nil;
		[controller.tableView reloadData];
		return;
	}
	NSArray *labels = @[ TGStr_Privacy_Gifts_ShowGiftButton(),
		TGStr_Privacy_Gifts_AcceptedTypes_Unlimited(),
		TGStr_Privacy_Gifts_AcceptedTypes_Limited(),
		TGStr_Privacy_Gifts_AcceptedTypes_Unique(),
		TGStr_Privacy_Gifts_AcceptedTypes_Channel(),
		TGStr_Privacy_Gifts_AcceptedTypes_Premium() ];
	NSMutableArray *actions = [NSMutableArray array];
	__weak typeof(self) weakSelf = self;
	__weak TGStarsDetailViewController *weakController = controller;
	for (NSInteger index = 0; index < labels.count; index++) {
		TGStarsGiftSetting setting = (TGStarsGiftSetting)index;
		BOOL on = TGStarsGiftSettingIsOn(settings, setting);
		[actions addObject:TGStarsAction(labels[index], on ? TGStr_PrivacySettings_PasscodeOn() : TGStr_PrivacySettings_PasscodeOff(), NO, ^{
			typeof(self) strongSelf = weakSelf;
			TGStarsDetailViewController *strongController = weakController;
			if (!strongSelf || !strongController)
				return;
			[TGStarsService setGiftSettings:TGStarsGiftSettingsByChanging(settings, setting, !on) completion:^(TDGiftSettings *fresh, TDError *error) {
				typeof(self) settingsSelf = weakSelf;
				TGStarsDetailViewController *settingsController = weakController;
				if (!settingsSelf || !settingsController)
					return;
				if (error != nil) {
					[settingsSelf showMessage:TGFriendlyErrorText(error.message, TGStr_Stars_TheSettingsCouldNotBeSaved())];
					return;
				}
				[settingsSelf configureGiftSettings:settingsController settings:fresh];
			}];
		})];
	}
	controller.pairs = @[];
	controller.actions = actions;
	controller.actionsComment = TGStr_Privacy_Gifts_AcceptedTypes_Info();
	[controller.tableView reloadData];
}

- (void)pushGiftSettings {
	NSArray *loadingPairs = @[ @[ TGStr_Channel_NotificationLoading(), @"..." ] ];
	TGStarsDetailViewController *controller = [TGStarsDetailViewController alloc];
	controller = [controller initWithTitle:TGStr_Privacy_Gifts()
									 pairs:loadingPairs
								   comment:nil];
	__weak typeof(self) weakSelf = self;
	__weak TGStarsDetailViewController *weakController = controller;
	[self.navigationController pushViewController:controller animated:YES];
	[TGStarsService giftSettingsWithCompletion:^(TDGiftSettings *settings, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		TGStarsDetailViewController *strongController = weakController;
		if (strongSelf && strongController)
			[strongSelf configureGiftSettings:strongController settings:error == nil ? settings : nil];
	}];
}

@end
