#ifdef TG_DEMO
#import "TGDemoSupport.h"
#endif
#import "TGRootSettingsViewController.h"
#import "TGRootListBridge.h"
#import "TGRootFields.h"
#import "TGNotificationCatalog.h"
#import "TGImageStaging.h"
#import "TGClient.h"
#import "TDLib.h"
#import "TGComplaintAlert.h"
#import "TGFriendlyError.h"
#import "TGNetworkDerivation.h"

#import "TGAccountManager.h"
#import "TGAccountSettingsViewController.h"
#import "TGActionSheet.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGAppLanguageViewController.h"
#import "TGAppearanceViewController.h"
#import "TGBotVerificationViewController.h"
#import "TGCallsViewController.h"
#import "TGChatViewController.h"
#import "TGClient+Network.h"
#import "TGAccountInfoService.h"
#import "TGChatService.h"
#import "TGClient+Contacts.h"
#import "TGDataViewController.h"
#import "TGEditProfileViewController.h"
#import "TGFileDownloadService.h"
#import "TGFolderListViewController.h"
#import "TGIcons.h"
#import "TGImageDecode.h"
#import "TGLocalization.h"
#import "TGNotificationSettingsViewController.h"
#import "TGPhoneFormat.h"
#import "TGPreferenceFlags.h"
#import "TGPreferences.h"
#import "TGPremiumViewController.h"
#import "TGPrivacyViewController.h"
#import "TGProxyViewController.h"
#import "TGPublicPostSearchViewController.h"
#import "TGSavedMessagesTagsViewController.h"
#import "TGSavedMessagesViewController.h"
#import "TGSessionsViewController.h"
#import "TGSettingsDefaults.h"
#import "TGSettingsService.h"
#import "TGStarsViewController.h"
#import "TGStoriesViewController.h"
#import "TGStringTruncation.h"
#import "TGStrings.h"
#import "TGTheme.h"
#import "TGWebViewController.h"
#import "RootViewController.h"
#import "TGAlertView.h"
#import "TGImageRender.h"

static const CGFloat kTGRootProfileAvatarSize = 70;

static BOOL TGRootShowInDetailPane(UIViewController *target) {
	if (!target || ![RootViewController isSplitLayoutActive])
		return NO;
	return [RootViewController pushInDetail:target];
}

@interface TGRootSettingsViewController () <TGRootListHandler, UIActionSheetDelegate, UIAlertViewDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate>

@property (nonatomic, strong) TGRootListBridge *list;
@property (nonatomic, strong) UIImage *accountPhoto;
@property (nonatomic, assign) int64_t accountPhotoUserId;
@property (nonatomic, strong) NSArray *suggestions;
@property (nonatomic, strong) NSString *proxyDetail;
@property (nonatomic, strong) NSString *premiumSummary;
@property (nonatomic, assign) NSInteger slotPendingSignOut;
@property (nonatomic, assign) BOOL pickingProfilePhoto;
@property (nonatomic, strong) NSArray *photoSheetActions;
@property (nonatomic, strong) UIPopoverController *pickerPopover;
@property (nonatomic, strong) id connectionStateObserverToken;
@property (nonatomic, strong) id accountSignOutFailedObserverToken;
@property (nonatomic, strong) id accountsChangedObserverToken;

@end

@implementation TGRootSettingsViewController

- (instancetype)init {
	TGRootListBridge *list = [[TGRootListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
	}
	return self;
}

- (void)dealloc {
	if (_connectionStateObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_connectionStateObserverToken];
	if (_accountSignOutFailedObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_accountSignOutFailedObserverToken];
	if (_accountsChangedObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_accountsChangedObserverToken];
}

- (void)viewDidLoad {
	[super viewDidLoad];
#ifdef TG_DEMO
	self.tableView.tableFooterView = TGDemoFooterView(self.view.bounds.size.width);
#endif

	__weak typeof(self) weakSelf = self;
	self.connectionStateObserverToken = [TGConnectionStateDidChange observeOnMainQueue:^(TGConnectionStateDidChangePayload *payload) {
		TGRootSettingsViewController *strongSelf = weakSelf;
		if (!strongSelf || !strongSelf.isViewLoaded || !strongSelf.view.window)
			return;
		[strongSelf loadProxyStatus];
	}];

	self.accountSignOutFailedObserverToken = [TGAccountSignOutFailed observeOnMainQueue:^{
		TGRootSettingsViewController *strongSelf = weakSelf;
		if (!strongSelf || !strongSelf.isViewLoaded || !strongSelf.view.window)
			return;
		[strongSelf refreshScreen];
		[[[TGAlertView alloc]
			initWithTitle:nil
			message:TGStr_Settings_SignOutFailedMessage()
			delegate:nil
			cancelButtonTitle:TGStr_Common_OK()
			otherButtonTitles:nil] show];
	}];

	self.accountsChangedObserverToken = [TGAccountsDidChange observeOnMainQueue:^{
		TGRootSettingsViewController *strongSelf = weakSelf;
		if (!strongSelf || !strongSelf.isViewLoaded || !strongSelf.view.window)
			return;
		[strongSelf loadAccountPhoto];
		[strongSelf refresh];
	}];

	[self loadRootPage];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[self loadProxyStatus];
	[self loadPremiumSummary];
	[self loadAccountPhoto];
	[self refreshScreen];
}

- (void)viewDidLayoutSubviews {
	self.bottomOverlayHeight = [self tabBarBottomInset];
	[super viewDidLayoutSubviews];
}

- (CGFloat)tabBarBottomInset {
	id tabs = self.tabBarController;
	if ([tabs isKindOfClass:[RootViewController class]]) {
		CGFloat inset = [(RootViewController *)tabs tabBarInsetForController:self];
		if (inset > 0)
			return inset;
	}
	return 7;
}

- (void)setEditing:(BOOL)editing animated:(BOOL)animated {
	[super setEditing:editing animated:animated];
	[self refreshScreen];
}

#pragma mark - list handler

- (void)refresh {
	[self.list loadWithCompletion:^(NSError *error) {
	}];
}

- (NSArray *)suggestionModels {
	NSMutableArray *models = [NSMutableArray array];
	for (NSDictionary *suggestion in self.suggestions) {
		[models addObject:@{
			@"key": suggestion[@"name"] ?: @"",
			@"title": suggestion[@"title"] ?: @"",
			@"subtitle": suggestion[@"subtitle"] ?: @"",
			@"userId": @0,
			@"current": @NO,
			@"unread": @0,
			@"removable": @NO,
			@"isAccount": @NO,
			@"isLink": @NO
		}];
	}
	return models;
}

- (NSArray *)accountModels {
	NSMutableArray *models = [NSMutableArray array];
	NSInteger currentSlot = [TGAccountManager shared].currentSlot;
	for (NSDictionary *account in [[TGAccountManager shared] accounts]) {
		NSInteger slot = [account[@"slot"] integerValue];
		BOOL current = slot == currentSlot;
		[models addObject:@{
			@"key": [NSString stringWithFormat:@"account.%ld", (long)slot],
			@"slot": @(slot),
			@"title": [self nameForAccount:account],
			@"subtitle": [self subtitleForAccount:account],
			@"userId": @([account[@"userId"] longLongValue]),
			@"current": @(current),
			@"unread": @([account[@"unread"] integerValue]),
			@"removable": @(!current),
			@"isAccount": @YES,
			@"isLink": @NO
		}];
	}
	if ([[TGAccountManager shared] canAddAccount]) {
		[models addObject:@{
			@"key": @"account.add",
			@"slot": @(-1),
			@"title": @"",
			@"subtitle": @"",
			@"userId": @0,
			@"current": @NO,
			@"unread": @0,
			@"removable": @NO,
			@"isAccount": @NO,
			@"isLink": @YES
		}];
	}
	return models;
}

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion {
	completion(@{@"suggestionRows": [self suggestionModels], @"accountRows": [self accountModels]}, nil);
}

- (NSInteger)rowOfSuggestionWithName:(NSString *)name {
	NSUInteger index = 0;
	for (NSDictionary *suggestion in self.suggestions) {
		if ([suggestion[@"name"] isEqualToString:name])
			return (NSInteger)index;
		index++;
	}
	return NSNotFound;
}

- (void)selectSuggestionRowsModel:(NSDictionary *)model {
	[self acceptSuggestionAtRow:[self rowOfSuggestionWithName:model[@"key"]]];
}

- (void)dismissSuggestionRowsModel:(NSDictionary *)model {
	[self dismissSuggestionAtRow:[self rowOfSuggestionWithName:model[@"key"]]];
}

- (void)selectAccountRowsModel:(NSDictionary *)model {
	if ([model[@"isAccount"] boolValue] && ![model[@"current"] boolValue])
		[[TGAccountManager shared] switchToSlot:[model[@"slot"] integerValue]];
}

- (void)removeAccountRowsModel:(NSDictionary *)model {
	[self presentSignOutOfSlot:[model[@"slot"] integerValue]
		forRowWithIdentifier:[NSString stringWithFormat:@"accounts_%@", model[@"key"]]];
}

#pragma mark - header

- (NSString *)displayName {
	NSDictionary *me = [TGSettingsService me];
	NSMutableString *name = [NSMutableString string];
	if ([me[@"first_name"] isKindOfClass:[NSString class]])
		[name appendString:me[@"first_name"]];
	if ([me[@"last_name"] isKindOfClass:[NSString class]] && [me[@"last_name"] length]) {
		if (name.length)
			[name appendString:@" "];
		[name appendString:me[@"last_name"]];
	}
	if (name.length)
		return name;
	if ([me[@"username"] isKindOfClass:[NSString class]] && [me[@"username"] length])
		return me[@"username"];
	return TGStr_Tour_Title1();
}

- (NSString *)connectionStatus {
	int64_t userId = [[TGSettingsService me][@"id"] longLongValue];
	NSString *connection = [TGSettingsService connectionStateTitleForState:[TGSettingsService connectionState]];
	if (connection.length)
		return [connection lowercaseString];
	if (!userId)
		return TGStr_State_connecting();
	return TGStr_Presence_online();
}

- (int64_t)accountUserId {
	return [[TGSettingsService me][@"id"] longLongValue];
}

- (id)profileAvatar {
	int64_t userId = [self accountUserId];
	if (self.accountPhoto && self.accountPhotoUserId == userId)
		return self.accountPhoto;
	NSString *name = [self displayName];
	NSString *initials = [TGSafeFirstCharacter(name.length ? name : TGStr_Tour_Title1()) uppercaseString];
	return [TGIcons avatarWithInitials:initials size:kTGRootProfileAvatarSize colourId:userId];
}

- (void)loadAccountPhoto {
	int64_t userId = [self accountUserId];
	if (self.accountPhoto && self.accountPhotoUserId == userId)
		return;
	NSNumber *fileId = [TGSettingsService photoFileIdForUserId:userId];
	if (!fileId)
		return;
	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService downloadFile:fileId.longLongValue completion:^(NSString *path) {
		if (!path.length)
			return;
		dispatch_async(TGImageDecodeQueue(), ^{
			UIImage *photo = nil;
			@autoreleasepool {
				photo = TGDecodeSquareThumbnail(path, kTGRootProfileAvatarSize);
			}
			if (!photo)
				return;
			dispatch_async(dispatch_get_main_queue(), ^{
				TGRootSettingsViewController *strongSelf = weakSelf;
				if (!strongSelf)
					return;
				strongSelf.accountPhoto = photo;
				strongSelf.accountPhotoUserId = userId;
				[strongSelf refreshScreen];
			});
		});
	}];
}

- (NSString *)versionFooter {
	NSDictionary *info = [NSBundle mainBundle].infoDictionary;
	NSString *version = TGStr_Settings_TelegramArmv7(info[@"CFBundleShortVersionString"] ?: @"", info[@"CFBundleVersion"] ?: @"");
	return [NSString stringWithFormat:@"%@\n%@", version, TGStr_Settings_UnofficialNotice()];
}

#pragma mark - photo

- (void)changeProfilePhoto:(id)sender {
	[self changeProfilePhoto];
}

- (void)changeProfilePhoto {
	NSMutableArray *actions = [NSMutableArray array];
	NSMutableArray *titles = [NSMutableArray array];
	if ([UIImagePickerController isSourceTypeAvailable:
			UIImagePickerControllerSourceTypeCamera]) {
		[titles addObject:TGStr_Common_TakePhoto()];
		[actions addObject:@"camera"];
	}
	if ([UIImagePickerController isSourceTypeAvailable:
			UIImagePickerControllerSourceTypePhotoLibrary]) {
		[titles addObject:TGStr_Media_ChooseFromGallery()];
		[actions addObject:@"library"];
	}
	if (!actions.count) {
		TGAlertView *alert = [TGAlertView alloc];
		alert = [alert initWithTitle:TGStr_Privacy_ProfilePhoto()
			message:TGStr_Settings_ThereIsNoCameraAndNo()
			delegate:nil
			cancelButtonTitle:TGStr_Common_OK()
			otherButtonTitles:nil];
		[alert show];
		return;
	}
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
		sheetWithTitle:nil
		delegate:self
		otherTitles:titles
		destructiveIndex:-1
		cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
		cancelButtonIndex:&cancelIndex];
	sheet.tag = 160;
	self.photoSheetActions = actions;
	[self showSheet:sheet forRowWithIdentifier:@"photo"];
}

- (void)presentProfilePhotoPickerFromSource:(UIImagePickerControllerSourceType)source {
	self.pickingProfilePhoto = YES;
	UIImagePickerController *picker = [[UIImagePickerController alloc] init];
	picker.sourceType = source;
	picker.delegate = self;
	picker.allowsEditing = YES;
	[self showPicker:picker];
}

- (void)takeProfilePhoto:(UIImage *)image {
	// Resize and encode off the main thread; the upload starts on main once the file is written.
	// A unique name keeps a second pick from overwriting a file an earlier upload still reads.
	NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:
		[NSString stringWithFormat:@"tg-profile-photo-%@.jpg", [[NSUUID UUID] UUIDString]]];
	__weak typeof(self) weakSelf = self;
	TGStageEncodedFile(^NSData * {
		CGSize size = image.size;
		CGFloat limit = 640.0f;
		CGFloat scale = MIN(1.0f, MIN(limit / MAX(size.width, 1.0f), limit / MAX(size.height, 1.0f)));
		UIImage *sized = image;
		if (scale < 1.0f || image.imageOrientation != UIImageOrientationUp) {
			CGSize target = CGSizeMake(floor(size.width * scale),
				floor(size.height * scale));
			sized = TGRenderImage(target, YES, 1.0f, ^{
				[image drawInRect:CGRectMake(0, 0, target.width, target.height)];
			}) ?: image;
		}
		return UIImageJPEGRepresentation(sized, 0.8f);
	}, path, ^(NSString *staged) {
		if (!staged)
			return;
		[TGSettingsService setProfilePhotoAtPath:staged completion:^(TDError *error) {
			[[NSFileManager defaultManager] removeItemAtPath:staged error:NULL];
			if (error)
				return;
			TGRootSettingsViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			strongSelf.accountPhoto = nil;
			[strongSelf loadAccountPhoto];
			[strongSelf refreshScreen];
		}];
	});
}

#pragma mark - pickers and sheets

- (void)showPicker:(UIImagePickerController *)picker {
	if (UI_USER_INTERFACE_IDIOM() != UIUserInterfaceIdiomPad || picker.sourceType == UIImagePickerControllerSourceTypeCamera) {
		[self presentViewController:picker animated:YES completion:nil];
		return;
	}
	[self dismissPickerPopover];
	UIPopoverController *popover =
		[[UIPopoverController alloc] initWithContentViewController:picker];
	self.pickerPopover = popover;
	[popover presentPopoverFromRect:[self rectForRowWithIdentifier:@"photo"]
		inView:self.tableView
		permittedArrowDirections:UIPopoverArrowDirectionAny
		animated:YES];
}

- (void)showSheet:(UIActionSheet *)sheet forRowWithIdentifier:(NSString *)identifier {
	CGRect rect = [self rectForRowWithIdentifier:identifier];
	if (UI_USER_INTERFACE_IDIOM() != UIUserInterfaceIdiomPad) {
		[sheet tg_showFromRect:rect inView:self.tableView];
		return;
	}
	[sheet showFromRect:rect inView:self.tableView animated:YES];
}

- (BOOL)dismissPickerPopover {
	if (!self.pickerPopover)
		return NO;
	[self.pickerPopover dismissPopoverAnimated:YES];
	self.pickerPopover = nil;
	return YES;
}

- (void)imagePickerController:(UIImagePickerController *)picker
	didFinishPickingMediaWithInfo:(NSDictionary *)info {
	if (![self dismissPickerPopover])
		[picker dismissViewControllerAnimated:YES completion:nil];
	UIImage *image = info[UIImagePickerControllerOriginalImage];
	if (self.pickingProfilePhoto) {
		self.pickingProfilePhoto = NO;
		UIImage *edited = info[UIImagePickerControllerEditedImage];
		if (edited)
			image = edited;
		if (image)
			[self takeProfilePhoto:image];
	}
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
	self.pickingProfilePhoto = NO;
	if (![self dismissPickerPopover])
		[picker dismissViewControllerAnimated:YES completion:nil];
}

- (void)actionSheet:(UIActionSheet *)sheet clickedButtonAtIndex:(NSInteger)index {
	if (index == sheet.cancelButtonIndex)
		return;

	if (sheet.tag == 180) {
		NSInteger slot = self.slotPendingSignOut;
		self.slotPendingSignOut = -1;
		[self setEditing:NO animated:YES];
		if (index == sheet.destructiveButtonIndex && slot >= 0)
			[[TGAccountManager shared] signOutOfSlot:slot];
		return;
	}

	if (sheet.tag == 160) {
		if ((NSUInteger)index >= self.photoSheetActions.count)
			return;
		[self presentProfilePhotoPickerFromSource:
				[self.photoSheetActions[index] isEqualToString:@"camera"]
				? UIImagePickerControllerSourceTypeCamera
				: UIImagePickerControllerSourceTypePhotoLibrary];
	}
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (buttonIndex == alertView.cancelButtonIndex)
		return;
	if (alertView.tag == 401)
		[self confirmedLogOut];
}

- (void)confirmedLogOut {
	[TGAccountInfoService logOutWithCompletion:^(__unused TDOk *ok, TDError *error) {
		if (error) {
			TGPrivacyComplain(TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()));
			return;
		}
		[TGSettingsService forgetAutoDownloadSettingsMirror];
		[[NSUserDefaults standardUserDefaults]
			removeObjectForKey:TGSettingsPresetDefaultsKey];
		[[NSUserDefaults standardUserDefaults] synchronize];
	}];
}

#pragma mark - rows

- (BOOL)showsSuggestions {
	return self.suggestions.count > 0;
}

- (void)loadSuggestions {
	if ([TGPreferences archiveSuggestionDismissed])
		return;
	__weak typeof(self) weakSelf = self;
	[TGSettingsService archiveChatListSettingsWithCompletion:^(TDArchiveChatListSettings *settings, TDError *error) {
		if (error)
			return;
		if (settings.archiveAndMuteNewChatsFromUnknownUsers)
			return;
		weakSelf.suggestions = @[ @{
			@"name" : @"suggestedActionEnableArchiveAndMuteNewChats",
			@"title" : TGStr_PrivacySettings_AutoArchive(),
			@"subtitle" : TGStr_PrivacySettings_AutoArchiveInfo()
		} ];
		[weakSelf refresh];
	}];
}

- (void)acceptSuggestionAtRow:(NSInteger)row {
	if ((NSUInteger)row >= self.suggestions.count)
		return;
	[TGSettingsService acceptArchiveAndMuteSuggestion];
	[self dismissSuggestionAtRow:row];
}

- (void)dismissSuggestionAtRow:(NSInteger)row {
	if ((NSUInteger)row >= self.suggestions.count)
		return;
	NSDictionary *suggestion = self.suggestions[row];
	if ([suggestion[@"name"] isEqualToString:@"suggestedActionEnableArchiveAndMuteNewChats"])
		[TGSettingsService hideArchiveAndMuteSuggestion];
	[TGPreferences setArchiveSuggestionDismissed:YES];
	NSMutableArray *rest = [self.suggestions mutableCopy];
	[rest removeObjectAtIndex:row];
	self.suggestions = rest;
	[self refresh];
}

- (NSString *)nameForAccount:(NSDictionary *)account {
	NSString *name = account[@"name"];
	if ([name isKindOfClass:[NSString class]] && name.length)
		return name;
	NSString *phone = account[@"phone"];
	if ([phone isKindOfClass:[NSString class]] && phone.length)
		return [[TGPhoneFormat instance] format:phone implicitPlus:true];
	return @"";
}

- (NSString *)subtitleForAccount:(NSDictionary *)account {
	NSString *phone = account[@"phone"];
	if ([phone isKindOfClass:[NSString class]] && phone.length)
		return [[TGPhoneFormat instance] format:phone implicitPlus:true];
	NSString *username = account[@"username"];
	if ([username isKindOfClass:[NSString class]] && username.length)
		return [@"@" stringByAppendingString:username];
	return @"";
}

- (void)presentSignOutOfSlot:(NSInteger)slot forRowWithIdentifier:(NSString *)identifier {
	self.slotPendingSignOut = slot;
	TGActionSheet *confirm = [[TGActionSheet alloc]
		initWithTitle:TGStr_Settings_LogoutConfirmationText()
		delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		destructiveButtonTitle:TGStr_Settings_Logout()
		otherButtonTitles:nil];
	confirm.tag = 180;
	[self showSheet:confirm forRowWithIdentifier:identifier];
}

- (void)confirmLogout {
	TGAlertView *confirm = [[TGAlertView alloc]
		initWithTitle:TGStr_LogoutOptions_Title()
		message:TGStr_Settings_LogoutConfirmationTitle()
		delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:TGStr_LogoutOptions_Title(), nil];
	confirm.tag = 401;
	[confirm show];
}

- (BOOL)showsStories {
	return [TGPreferenceFlags storiesEnabled];
}

- (BOOL)showsLogout {
	return self.isEditing;
}

#pragma mark - loading

- (void)loadRootPage {
	[self loadSuggestions];
	[self loadProxyStatus];
	[self loadPremiumSummary];
}

- (void)loadPremiumSummary {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService premiumStateWithCompletion:^(NSString *summary, TDError *error) {
		weakSelf.premiumSummary = [summary isKindOfClass:[NSString class]]
			? summary
			: nil;
		[weakSelf refreshScreen];
	}];
}

- (void)loadProxyStatus {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService activeProxyWithCompletion:^(TDAddedProxy *proxy, TDError *error) {
		if (error) {
			weakSelf.proxyDetail = nil;
			[weakSelf refreshScreen];
			return;
		}
		if (!proxy) {
			weakSelf.proxyDetail = TGStr_VoiceOver_Common_Off();
			[weakSelf refreshScreen];
			return;
		}
		[TGPreferences setLastEnabledProxyId:proxy.identifier];
		NSString *server = proxy.proxy.server;
		NSString *type = TGProxyKindTitle(TGNetworkProxyKind(proxy.proxy.type));
		if (!server.length) {
			weakSelf.proxyDetail = TGStr_VoiceOver_Common_On();
		} else {
			weakSelf.proxyDetail = [NSString stringWithFormat:@"%@ (%@)", server, type];
		}
		[weakSelf refreshScreen];
	}];
}

#pragma mark - actions

- (void)openDestination:(UIViewController *)next {
	if (!next)
		return;
	if (TGRootShowInDetailPane(next))
		return;
	[self.navigationController pushViewController:next animated:YES];
}

- (void)openURLString:(NSString *)url {
	UIViewController *browser = [TGWebViewController controllerForURLString:url];
	if (browser)
		[self openDestination:browser];
	else
		[TGWebViewController openURLString:url fromViewController:self];
}

- (UIViewController *)savedMessagesController {
	int64_t chatId = [TGSettingsService savedMessagesChatId];
	if ([TGPreferences savedMessagesShowsTopics] || !chatId)
		return [[TGSavedMessagesViewController alloc] init];
	TGChatViewController *chat = [[TGChatViewController alloc] init];
	chat.chatId = chatId;
	chat.chatTitle = TGStr_Settings_SavedMessages();
	return chat;
}

- (void)showSupportChatCouldNotBeOpened {
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:TGStr_SettingsSearch_Synonyms_Support()
		message:TGStr_Settings_TheSupportChatCouldNotBe()
		delegate:nil
		cancelButtonTitle:TGStr_Common_OK()
		otherButtonTitles:nil];
	[alert show];
}

- (void)openSupportChat:(int64_t)chatId title:(NSString *)title {
	if (!self.navigationController) {
		[self showSupportChatCouldNotBeOpened];
		return;
	}
	TGChatViewController *chat = [[TGChatViewController alloc] init];
	chat.chatId = chatId;
	chat.chatTitle = title.length ? title : @"Telegram Support";
	[self openDestination:chat];
}

- (void)addAccount {
	[[TGAccountManager shared] beginAddingAccount];
}

- (void)openMyProfile {
	[self openDestination:[[TGEditProfileViewController alloc] init]];
}

- (void)openMyAccount {
	[self openDestination:[[TGAccountSettingsViewController alloc] init]];
}

- (void)openProxy {
	[self openDestination:[[TGProxyViewController alloc] init]];
}

- (void)openSavedMessages {
	[self openDestination:[self savedMessagesController]];
}

- (void)openMessageTags {
	[self openDestination:[[TGSavedMessagesTagsViewController alloc] initWithTopicId:0]];
}

- (void)openRecentCalls {
	TGCallsViewController *calls = [[TGCallsViewController alloc] init];
	calls.pushedStandalone = YES;
	[self openDestination:calls];
}

- (void)openDevices {
	[self openDestination:[[TGSessionsViewController alloc] init]];
}

- (void)openChatFolders {
	[self openDestination:[[TGFolderListViewController alloc] init]];
}

- (void)openMyStories {
	[self openDestination:[TGStoriesViewController myStoriesController]];
}

- (void)openNotifications {
	[self openDestination:[[TGNotificationSettingsViewController alloc] init]];
}

- (void)openPrivacy {
	[self openDestination:[[TGPrivacyViewController alloc] init]];
}

- (void)openData {
	[self openDestination:[[TGDataViewController alloc] init]];
}

- (void)openAppearance {
	[self openDestination:[[TGAppearanceViewController alloc] init]];
}

- (void)openAppLanguage {
	[self openDestination:[[TGAppLanguageViewController alloc] init]];
}

- (void)openPremium {
	[self openDestination:[[TGPremiumViewController alloc] init]];
}

- (void)openStars {
	[self openDestination:[[TGStarsViewController alloc] init]];
}

- (void)openVerifiedAccounts {
	[self openDestination:[[TGBotVerificationViewController alloc] init]];
}

- (void)openPublicPostSearch {
	[self openDestination:[[TGPublicPostSearchViewController alloc] init]];
}

- (void)openSupport {
	__weak typeof(self) weakSelf = self;
	[TGChatService supportChatWithCompletion:^(int64_t chatId, NSString *title, TDError *error) {
		if (error) {
			[weakSelf showSupportChatCouldNotBeOpened];
			return;
		}
		[weakSelf openSupportChat:chatId title:title];
	}];
}

- (void)openFAQ {
	[self openURLString:@"https://telegram.org/faq"];
}

- (void)openPrivacyPolicy {
	[self openURLString:@"https://telegram.org/privacy"];
}

@end
