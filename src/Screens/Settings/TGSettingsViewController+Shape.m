#import "TGImageDecode.h"
#import "TGAccountUsernamesViewController.h"
#import "TGAccountSettingsViewController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGNotificationManager.h"
#import "TGSettingsViewController.h"
#import "TGEmoji.h"
#import "RootViewController.h"
#import "TGTheme.h"
#import "TGSessionsViewController.h"
#import "TGDeviceViewController.h"
#import "TGWebBrowserSettingsViewController.h"
#import "TGDevice.h"
#import "TGProxyViewController.h"
#import "TGPrivacyViewController.h"
#import "TGPrivacyViewController.h"
#import "TGTabBar.h"
#import "TGSettingsService.h"
#import "TGPreferenceFlags.h"
#import "TGCapabilities.h"
#import "TGAccountManager.h"
#import "TGPhoneFormat.h"
#import "TGIcons.h"
#import <QuartzCore/QuartzCore.h>
#import "TGSettingsViewControllerInternal.h"

@implementation TGSettingsViewController (Shape)

#pragma mark - account switch

+ (void)resetAutoDownloadPresetCacheForAccountSwitch {
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	[defaults removeObjectForKey:TGSettingsPresetDefaultsKey];
	[defaults synchronize];
}

#pragma mark - shape

+ (NSArray *)networkKinds {
	static NSArray *kinds = nil;
	if (!kinds)
		kinds = @[ @"wifi", @"mobile", @"roaming" ];
	return kinds;
}

+ (NSArray *)networkTitles {
	return @[ TGStr_NetworkUsageSettings_Wifi(),
		TGStr_NetworkUsageSettings_Cellular(),
		TGStr_Settings_Roaming() ];
}

+ (NSArray *)presetNames {
	static NSArray *names = nil;
	if (!names)
		names = @[ @"low", @"medium", @"high" ];
	return names;
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
	if (self.page == TGSettingsPageRoot)
		return ([self showsSuggestions] ? 10 : 9) + (self.tableView.isEditing ? 1 : 0);
	return 6;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	return [self rootRowsInSection:section];
}

- (NSInteger)rootRowsInSection:(NSInteger)section {
	switch ([self rootKindForSection:section]) {
		case TGSettingsRootKindSuggestions:
			return (NSInteger)self.suggestions.count;
		case TGSettingsRootKindPhoto:
			return 1;
		case TGSettingsRootKindAccounts: {
			NSInteger rows = (NSInteger)[[TGAccountManager shared] accounts].count;
			return rows + ([[TGAccountManager shared] canAddAccount] ? 1 : 0);
		}
		case TGSettingsRootKindProfile:
			return (NSInteger)[TGSettingsViewController profileRows].count;
		case TGSettingsRootKindProxy:
			return (NSInteger)[TGSettingsViewController proxyRows].count;
		case TGSettingsRootKindShortcuts:
			return (NSInteger)[TGSettingsViewController shortcutRows].count - ([TGPreferenceFlags storiesEnabled] ? 0 : 1);
		case TGSettingsRootKindAdvanced:
			return (NSInteger)[TGSettingsViewController advancedRows].count;
		case TGSettingsRootKindPayment:
			return (NSInteger)[TGSettingsViewController paymentRows].count;
		case TGSettingsRootKindExtra:
			return (NSInteger)[TGSettingsViewController extraRows].count;
		case TGSettingsRootKindHelp:
			return (NSInteger)[TGSettingsViewController helpRows].count;
		default:
			break;
	}
	return 1;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
	return nil;
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
	if (self.page == TGSettingsPageRoot)
		return [self rootFooterForSection:section];
	return nil;
}

- (NSString *)rootFooterForSection:(NSInteger)section {
	return nil;
}

@end
