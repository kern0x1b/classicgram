#import <UIKit/UIKit.h>
#import "TGSettingsViewController.h"
#import "TGInAppNotificationPreferences.h"

extern const CGFloat kHeaderHeight;
extern const CGFloat kHeaderAvatar;

enum {
	TGSettingsRootKindSuggestions = 0,
	TGSettingsRootKindPhoto,
	TGSettingsRootKindAccounts,
	TGSettingsRootKindProfile,
	TGSettingsRootKindProxy,
	TGSettingsRootKindShortcuts,
	TGSettingsRootKindAdvanced,
	TGSettingsRootKindPayment,
	TGSettingsRootKindExtra,
	TGSettingsRootKindHelp,
	TGSettingsRootKindLogout
};

extern NSString *const TGSettingsPresetDefaultsKey;
extern NSString *const TGSettingsSavedPresetsKey;
extern NSString *const TGSettingsSavedCustomSettingsKey;
extern NSString *const TGSettingsLessCallDataKey;
extern NSString *const TGSettingsArchiveSuggestionKey;
extern NSString *TGSettingsReactionSourceKey(void);
extern NSString *TGSettingsReactionPreviewKey(void);
extern NSString *TGSettingsPollVoteSourceKey(void);
extern NSString *const TGSettingsLastProxyKey;
extern NSString *const TGSettingsContactRegisteredOption;
extern NSString *const TGSettingsStoriesExceptionsScope;
extern NSString *const TGSettingsWallpaperBlurKey;
extern NSString *const TGSettingsTopChatsOption;

BOOL TGSettingsTabletLayout(void);

BOOL TGSettingsShowInDetailPane(UIViewController *sender,
	UIViewController *target);

CGFloat TGSettingsScreenWidth(void);

CGFloat TGSettingsGroupedInset(CGFloat width);

NSString *TGSettingsBytes(long long bytes);

NSString *TGSettingsDuration(double seconds);

@interface TGSettingsViewController () <UIActionSheetDelegate, UIAlertViewDelegate,
	UIImagePickerControllerDelegate, UINavigationControllerDelegate>
@property (nonatomic, assign) NSInteger slotPendingSignOut;
@property (nonatomic, strong) UIImageView *avatarView;
@property (nonatomic, strong) UILabel *headerNameLabel;
@property (nonatomic, strong) UILabel *headerStatusLabel;
@property (nonatomic, strong) NSMutableDictionary *archive;
@property (nonatomic, strong) NSArray *suggestions;
@property (nonatomic, strong) NSString *proxyDetail;
@property (nonatomic, strong) NSString *premiumSummary;
@property (nonatomic, assign) NSInteger activeProxyId;
@property (nonatomic, strong) id connectionStateObserverToken;
@property (nonatomic, strong) id accountSignOutFailedObserverToken;
@property (nonatomic, strong) id accountsChangedObserverToken;
@property (nonatomic, assign) BOOL pickingProfilePhoto;
@property (nonatomic, strong) UIPopoverController *pickerPopover;
@property (nonatomic, strong) NSArray *photoSheetActions;
@property (nonatomic, assign) BOOL detailPaneShown;
- (void)openViewController:(UIViewController *)next;
- (void)updateEditButton;
- (UIView *)disclosureAccessory;
- (UIView *)checkAccessory;
- (void)markDisclosure:(UITableViewCell *)cell;
- (void)markChecked:(BOOL)checked on:(UITableViewCell *)cell;
- (id)init;
- (void)viewDidLoad;
- (NSString *)titleForCurrentPage;
- (void)editTapped;
- (void)applyTheme;
- (void)viewWillAppear:(BOOL)animated;
- (void)openPage:(TGSettingsPage)page;
@end

@interface TGSettingsViewController (Header)

- (void)applyBottomBarInset;
- (void)buildHeader;
- (NSString *)displayName;
- (NSString *)initialsForName:(NSString *)name;
- (void)refreshHeader;
- (void)buildVersionFooter;
- (void)buildHeaderAvatarIn:(UIView *)header
					forName:(NSString *)name
					account:(NSDictionary *)me;
- (void)buildHeaderNameLabelIn:(UIView *)header
						 width:(CGFloat)width
						  name:(NSString *)name;
- (void)buildHeaderStatusLabelIn:(UIView *)header
						   width:(CGFloat)width;
- (void)viewDidLayoutSubviews;
- (void)layoutHeaderForWidth:(CGFloat)width;
- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section;
- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section;
- (CGFloat)tableView:(UITableView *)tableView heightForFooterInSection:(NSInteger)section;
- (CGFloat)commentHeightForCaption:(NSString *)caption;
- (UIView *)tableView:(UITableView *)tableView viewForFooterInSection:(NSInteger)section;

@end

@interface TGSettingsViewController (Loading)

- (void)loadForPage;
- (void)loadProxyStatus;
- (void)loadRootPage;
- (void)loadPremiumSummary;
- (void)loadSuggestions;
- (BOOL)showsSuggestions;
- (NSInteger)rootKindForSection:(NSInteger)section;
- (void)acceptSuggestionAtRow:(NSInteger)row;
- (void)dismissSuggestionAtRow:(NSInteger)row;
- (void)suggestionDismissTapped:(UIButton *)button;

@end

@interface TGSettingsViewController (Dialogs)

- (void)showPicker:(UIImagePickerController *)picker;
- (void)showSheet:(UIActionSheet *)sheet;
- (CGRect)anchorRect;
- (BOOL)dismissPickerPopover;
- (void)actionSheet:(UIActionSheet *)sheet clickedButtonAtIndex:(NSInteger)index;
- (void)toggleProxyFromSheet;
- (void)imagePickerController:(UIImagePickerController *)picker
	didFinishPickingMediaWithInfo:(NSDictionary *)info;
- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker;
- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex;
- (void)confirmedLogOut;

@end

@interface TGSettingsViewController (Taps)

- (UIViewController *)savedMessagesController;
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath;
- (void)handleSelectionAtIndexPath:(NSIndexPath *)indexPath
						   inTable:(UITableView *)tableView;
- (void)tapRootRowAtIndexPath:(NSIndexPath *)indexPath;
- (void)tapShortcutRow:(NSInteger)row;
- (void)tapAdvancedRow:(NSInteger)row;
- (void)tapPaymentRow:(NSInteger)row;
- (void)tapData:(NSIndexPath *)indexPath;
- (void)confirmLogout;
- (void)openHelp:(NSInteger)row;
- (void)openSupportChat:(int64_t)chatId title:(NSString *)title;

@end

@interface TGSettingsViewController (Rows)

+ (NSArray *)accountsRows;
+ (NSArray *)profileRows;
+ (NSArray *)proxyRows;
+ (NSArray *)shortcutRows;
+ (NSArray *)advancedRows;
+ (NSArray *)paymentRows;
+ (NSArray *)extraRows;
+ (NSArray *)helpRows;
- (UITableViewCell *)tableView:(UITableView *)tableView
		 cellForRowAtIndexPath:(NSIndexPath *)indexPath;
- (UITableViewCell *)fillRootCell:(UITableViewCell *)cell at:(NSIndexPath *)indexPath;
- (NSArray *)rootRowTableForKind:(NSInteger)kind;
- (void)decorateRootCell:(UITableViewCell *)cell
					kind:(NSInteger)kind
				   title:(NSString *)title;
- (UITableViewCell *)profilePhotoCellInTable:(UITableView *)tableView;
- (void)changePhotoButtonPressed;
- (void)presentProfilePhotoPickerFromSource:(UIImagePickerControllerSourceType)source;
- (void)takeProfilePhoto:(UIImage *)image;
- (UITableViewCell *)logoutCellInTable:(UITableView *)tableView;
- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath;
- (UITableViewCell *)suggestionCellInTable:(UITableView *)tableView
										at:(NSIndexPath *)indexPath;

@end

@interface TGSettingsViewController (RTLMirroring)

- (void)tableView:(UITableView *)tableView
	  willDisplayCell:(UITableViewCell *)cell
	forRowAtIndexPath:(NSIndexPath *)indexPath;

@end

@interface TGSettingsViewController (Shape)

+ (NSArray *)networkKinds;
+ (NSArray *)networkTitles;
+ (NSArray *)presetNames;
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView;
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section;
- (NSInteger)rootRowsInSection:(NSInteger)section;
- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section;
- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section;
- (NSString *)rootFooterForSection:(NSInteger)section;

@end
