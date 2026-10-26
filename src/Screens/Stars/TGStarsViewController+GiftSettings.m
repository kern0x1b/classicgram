#import "TGStarsViewController.h"
#import "TGFriendlyError.h"
#import "TGStarsViewControllerInternal.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Payments.h"
#import "TGUpgradedGiftInfoViewController.h"
#import "TGForwardPicker.h"
#import "TGAlertView.h"
#import "TGActionSheet.h"
#import "TGTheme.h"
#import "TGIcons.h"
@implementation TGStarsViewController (GiftSettings)

- (void)configureGiftSettings:(TGStarsDetailViewController *)controller
					 settings:(NSDictionary *)settings {
	if (![settings isKindOfClass:[NSDictionary class]]) {
		controller.pairs = @[ @[ TGStr_Settings_Title(), TGStr_Gift_View_UnavailableTitle() ] ];
		controller.actions = nil;
		[controller.tableView reloadData];
		return;
	}
	NSArray *keys = @[ @"showGiftButton", @"unlimited", @"limited",
		@"upgraded", @"fromChannels", @"premiumSubscription" ];
	NSArray *labels = @[ TGStr_Privacy_Gifts_ShowGiftButton(),
		TGStr_Privacy_Gifts_AcceptedTypes_Unlimited(),
		TGStr_Privacy_Gifts_AcceptedTypes_Limited(),
		TGStr_Privacy_Gifts_AcceptedTypes_Unique(),
		TGStr_Privacy_Gifts_AcceptedTypes_Channel(),
		TGStr_Privacy_Gifts_AcceptedTypes_Premium() ];
	NSMutableArray *actions = [NSMutableArray array];
	__weak typeof(self) weakSelf = self;
	__weak TGStarsDetailViewController *weakController = controller;
	for (NSInteger index = 0; index < keys.count; index++) {
		NSString *key = keys[index];
		BOOL on = [settings[key] boolValue];
		[actions addObject:TGStarsAction(labels[index], on ? TGStr_PrivacySettings_PasscodeOn() : TGStr_PrivacySettings_PasscodeOff(), NO, ^{
			typeof(self) strongSelf = weakSelf;
			TGStarsDetailViewController *strongController = weakController;
			if (!strongSelf || !strongController)
				return;
			NSMutableDictionary *updated =
				[NSMutableDictionary dictionaryWithDictionary:settings];
			updated[key] = @(!on);
			[[TGClient shared] setGiftSettings:updated completion:^(BOOL ok, NSString *error) {
				typeof(self) settingsSelf = weakSelf;
				TGStarsDetailViewController *settingsController = weakController;
				if (!settingsSelf || !settingsController)
					return;
				if (!ok)
					[settingsSelf showMessage:TGFriendlyErrorText(error, TGStr_Stars_TheSettingsCouldNotBeSaved())];
				[[TGClient shared] giftSettingsWithCompletion:^(NSDictionary *fresh) {
					typeof(self) innerSelf = weakSelf;
					TGStarsDetailViewController *innerController = weakController;
					if (innerSelf && innerController)
						[innerSelf configureGiftSettings:innerController settings:fresh];
				}];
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
	[[TGClient shared] giftSettingsWithCompletion:^(NSDictionary *settings) {
		typeof(self) strongSelf = weakSelf;
		TGStarsDetailViewController *strongController = weakController;
		if (strongSelf && strongController)
			[strongSelf configureGiftSettings:strongController settings:settings];
	}];
}

@end
