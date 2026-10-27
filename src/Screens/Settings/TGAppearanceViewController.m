#import "TGAppearanceViewController.h"
#import "TGAppearanceScreen.h"
#import "TGChatListLayoutViewController.h"
#import "TGPreferenceFlags.h"
#import "TGSettingsViewControllerInternal.h"
#import "TGStickersViewController.h"
#import "TGStrings.h"
#import "TGTabBar.h"
#import "TGTableRow.h"
#import "TGTextSizeViewController.h"
#import "TGTheme.h"

@interface TGAppearanceViewController () <TGAppearanceScreenSource>

@end

@implementation TGAppearanceViewController

- (instancetype)init {
	__block __weak TGAppearanceViewController *source = nil;
	self = [super initWithBuilder:^{ return TGAppearanceScreenBuild(source); } style:TGAppearanceScreenStyle()];
	if (!self)
		return nil;
	source = self;
	return self;
}

- (NSArray *)backgroundRows {
	__weak typeof(self) weakSelf = self;
	TGTableRow *row = [TGTableRow disclosureRowWithIdentifier:@"background.wallpaper"
		title:TGStr_Settings_ChatBackground()
		detail:[TGTheme shared].wallpaper ? TGStr_Wallpaper_Set() : TGStr_Stickers_SuggestNone()
		action:^{
			TGSettingsViewController *next = [[TGSettingsViewController alloc] init];
			next.page = (TGSettingsPage)TGSettingsPageWallpaper;
			[weakSelf.navigationController pushViewController:next animated:YES];
		}];
	return @[ [row styledWithTitleStyle:TGTableTextStyleBold17
		detailStyle:TGTableTextStyleSystem
		detailLines:1
		disclosed:YES] ];
}

- (NSArray *)messageRows {
	__weak typeof(self) weakSelf = self;
	TGTableRow *textSize = [TGTableRow disclosureRowWithIdentifier:@"message.text_size"
		title:TGStr_ChatSettings_TextSize()
		detail:[NSString stringWithFormat:@"%.0f %@", [TGTheme shared].messageFontSize,
			TGStr_ChatSettings_TextSizeUnits()]
		action:^{
			[weakSelf.navigationController pushViewController:[[TGTextSizeViewController alloc] init] animated:YES];
		}];
	TGTableRow *stickers = [TGTableRow disclosureRowWithIdentifier:@"message.stickers"
		title:TGStr_ChatSettings_StickersAndReactions()
		detail:nil
		action:^{
			[weakSelf.navigationController pushViewController:[[TGStickersViewController alloc] initWithPage:TGStickersPageRoot] animated:YES];
		}];
	return @[
		[textSize styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:YES],
		[stickers styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:YES]
	];
}

- (NSArray *)chatRows {
	__weak typeof(self) weakSelf = self;
	TGTableRow *layout = [TGTableRow disclosureRowWithIdentifier:@"chats.layout"
		title:TGStr_Settings_ChatList()
		detail:[TGPreferenceFlags chatListLayoutTitle]
		action:^{
			[weakSelf.navigationController pushViewController:[[TGChatListLayoutViewController alloc] init] animated:YES];
		}];
	TGTableRow *stories = [TGTableRow switchRowWithIdentifier:@"chats.stories"
		title:TGStr_Settings_ShowStories()
		on:[TGPreferenceFlags storiesEnabled]
		changed:^(BOOL on) {
			[TGPreferenceFlags setStoriesEnabled:on];
		}];
	TGTableRow *savedList = [TGTableRow switchRowWithIdentifier:@"chats.saved_list"
		title:TGStr_Settings_SavedMessagesAsList()
		on:[TGPreferenceFlags savedMessagesShowsTopics]
		changed:^(BOOL on) {
			[TGPreferenceFlags setSavedMessagesShowsTopics:on];
		}];
	TGTableRow *callsTab = [TGTableRow switchRowWithIdentifier:@"chats.calls_tab"
		title:TGStr_CallSettings_TabIcon()
		on:[TGTabBar callsTabEnabled]
		changed:^(BOOL on) {
			[TGTabBar setCallsTabEnabled:on];
		}];
	return @[
		[layout styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:YES],
		[stories styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:NO],
		[savedList styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:NO],
		[callsTab styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:NO]
	];
}

@end
