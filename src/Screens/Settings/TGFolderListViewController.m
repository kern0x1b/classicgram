#import "TGFolderListViewController.h"
#import "TGNotificationCatalog.h"
#import "TDError.h"
#import "TDLib.h"
#import "TGFolderListListBridge.h"
#import "TGFolderListRowFields.h"
#import "TGFolderSupport.h"
#import "TGFolderEditorViewController.h"
#import "TGFolderChatCount.h"
#import "TGFriendlyError.h"
#import "TGClient.h"
#import "TGClient+ChatList.h"
#import "TGFolderService.h"
#import "TGPremiumService.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTheme.h"
#import "TGAlertView.h"
#import "TGSnackbar.h"
#import "TGChatService.h"
#import "TGSettingsService.h"

static const CGFloat kCaptionInset = 20.0f;

@interface TGFolderListViewController () <TGFolderListListHandler>

@property (nonatomic, strong) TGFolderListListBridge *list;
@property (nonatomic, strong) NSMutableArray *folders;
@property (nonatomic, strong) NSMutableDictionary *counts;
@property (nonatomic, strong) NSMutableDictionary *icons;
@property (nonatomic, strong) NSArray *recommended;
@property (nonatomic, assign) NSInteger mainListPosition;
@property (nonatomic, assign) NSInteger folderLimit;
@property (nonatomic, assign) BOOL orderDirty;
@property (nonatomic, assign) BOOL refreshPending;
@property (nonatomic, strong) id foldersDidChangeObserverToken;
@property (nonatomic, strong) id chatsDidChangeObserverToken;
@property (nonatomic, strong) id archivedChatsDidChangeObserverToken;
@property (nonatomic, strong) UILabel *statusLabel;

@end

@implementation TGFolderListViewController

- (instancetype)init {
	TGFolderListListBridge *list = [[TGFolderListListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	self.list = list;
	list.handler = self;
	_folders = [NSMutableArray array];
	_counts = [NSMutableDictionary dictionary];
	_icons = [NSMutableDictionary dictionary];
	_recommended = [NSArray array];
	_mainListPosition = [TGSettingsService mainChatListPosition];
	return self;
}

- (void)dealloc {
	if (self.foldersDidChangeObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.foldersDidChangeObserverToken];
	if (self.chatsDidChangeObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.chatsDidChangeObserverToken];
	if (self.archivedChatsDidChangeObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.archivedChatsDidChangeObserverToken];
}

#pragma mark - lifecycle

- (void)viewDidLoad {
	[super viewDidLoad];
	[self buildStatusLabel];
	[self observeFolderChanges];
	[self loadFolderLimit];
	[self loadFolders];
	[self loadRecommended];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[self.counts removeAllObjects];
	[self loadFolders];
}

- (void)viewWillDisappear:(BOOL)animated {
	[super viewWillDisappear:animated];
	[self commitOrder];
}

- (void)viewWillLayoutSubviews {
	[super viewWillLayoutSubviews];
	[self layoutStatusLabel];
}

- (void)setEditing:(BOOL)editing animated:(BOOL)animated {
	[super setEditing:editing animated:animated];
	if (!editing)
		[self commitOrder];
}

- (void)observeFolderChanges {
	if (self.foldersDidChangeObserverToken)
		return;
	__weak typeof(self) weakSelf = self;
	self.foldersDidChangeObserverToken = [TGChatFoldersDidChange observe:^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf foldersDidChange];
	}];
	self.chatsDidChangeObserverToken = [TGChatsDidChange observeOnMainQueue:^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (strongSelf)
			[strongSelf refreshCounts];
	}];
	self.archivedChatsDidChangeObserverToken = [TGArchivedChatsDidChange observeOnMainQueue:^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (strongSelf)
			[strongSelf refreshCounts];
	}];
	[TGFolderService beginObservingFolderChanges];
}

- (void)foldersDidChange {
	if (self.tableView.isEditing)
		return;
	[self.counts removeAllObjects];
	[self loadFolders];
	[self loadRecommended];
}

#pragma mark - data

- (void)loadFolders {
	NSArray *known = [TGSettingsService folders];
	if (![known isKindOfClass:[NSArray class]])
		known = nil;
	[self.folders removeAllObjects];
	for (NSDictionary *folder in known) {
		if ([folder isKindOfClass:[NSDictionary class]] && folder[@"id"])
			[self.folders addObject:folder];
	}
	if (!self.orderDirty)
		self.mainListPosition = [TGSettingsService mainChatListPosition];
	if (self.mainListPosition > (NSInteger)self.folders.count)
		self.mainListPosition = (NSInteger)self.folders.count;

	if (![TGSettingsService available] && self.folders.count == 0)
		[self showStatus:TGStr_Folders_NotConnected()];
	else if (self.folders.count == 0)
		[self showStatus:TGStr_Folders_NoFoldersYet()];
	else
		[self showStatus:nil];

	[self reloadModelsAndRefresh];
	[self refreshCounts];
}

- (void)refreshCounts {
	__weak typeof(self) weakSelf = self;
	for (NSDictionary *folder in self.folders) {
		NSNumber *identifier = folder[@"id"];
		if (![identifier isKindOfClass:[NSNumber class]])
			continue;
		if (self.counts[identifier])
			continue;
		[TGFolderService folderWithId:identifier.integerValue
							 completion:^(TDChatFolder *definition, TDError *error) {
								 if (error || !definition)
									 return;
								 NSString *icon = definition.icon.name;
								 if (icon.length)
									 weakSelf.icons[identifier] = icon;
								 [TGFolderService chatCountForFolder:definition completion:^(NSInteger count, TDError *countError) {
									 TGFolderListViewController *strongSelf = weakSelf;
									 if (!strongSelf || countError)
										 return;
									 if (!TGFolderChatCountIsTrustworthy(count,
											 [TGChatService chatListsAreLoaded]))
										 return;
									 strongSelf.counts[identifier] = @(count);
									 [strongSelf scheduleRefresh];
								 }];
							 }];
	}
}

- (void)scheduleRefresh {
	if (self.refreshPending)
		return;
	self.refreshPending = YES;
	__weak typeof(self) weakSelf = self;
	dispatch_async(dispatch_get_main_queue(), ^{
		TGFolderListViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.refreshPending = NO;
		[strongSelf reloadModelsAndRefresh];
	});
}

- (void)loadRecommended {
	__weak typeof(self) weakSelf = self;
	[TGFolderService recommendedFoldersWithCompletion:^(NSArray *entries, TDError *error) {
		TGFolderListViewController *strongSelf = weakSelf;
		if (!strongSelf || error)
			return;
		strongSelf.recommended = entries;
		[strongSelf reloadModelsAndRefresh];
	}];
}

- (void)addRecommendedEntry:(TDRecommendedChatFolder *)entry {
	if (![entry isKindOfClass:[TDRecommendedChatFolder class]])
		return;
	if ([self folderLimitReached]) {
		[TGFolderSupport showFolderLimitAlertForLimit:self.folderLimit];
		return;
	}

	__weak typeof(self) weakSelf = self;
	[TGFolderService saveFolder:entry.folder folderId:0 completion:^(NSInteger savedId, TDError *error) {
		TGFolderListViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			if ([strongSelf folderLimitReached]) {
				[TGFolderSupport showFolderLimitAlertForLimit:strongSelf.folderLimit];
				return;
			}
			TGAlertView *alert = [[TGAlertView alloc]
					initWithTitle:TGStr_Folders_FolderNotSaved()
						  message:TGFriendlyErrorText(error.message, TGStr_Folders_TelegramRefusedThisFolderItMay())
				cancelButtonTitle:TGStr_Common_OK()
					okButtonTitle:nil
				  completionBlock:nil];
			[alert show];
			return;
		}
		[strongSelf loadFolders];
		[strongSelf loadRecommended];
	}];
}

- (void)loadFolderLimit {
	__weak typeof(self) weakSelf = self;
	[TGPremiumService effectivePremiumLimit:@"chatFolderCount"
								  completion:^(NSInteger value, TDError *error) {
									  TGFolderListViewController *strongSelf = weakSelf;
									  if (!strongSelf || error != nil || value <= 0 || strongSelf.folderLimit == value)
										  return;
									  strongSelf.folderLimit = value;
									  [strongSelf reloadModelsAndRefresh];
								  }];
}

- (BOOL)folderLimitReached {
	NSArray *known = [TGSettingsService folders];
	NSInteger count = [known isKindOfClass:[NSArray class]] ? (NSInteger)known.count : 0;
	return self.folderLimit > 0 && count >= self.folderLimit;
}

- (NSInteger)indexOfFolderWithIdentifier:(NSNumber *)identifier {
	for (NSInteger index = 0; index < (NSInteger)self.folders.count; index++) {
		if ([self.folders[(NSUInteger)index][@"id"] isEqual:identifier])
			return index;
	}
	return -1;
}

- (NSMutableArray *)combinedListRows {
	NSMutableArray *combined = [NSMutableArray arrayWithArray:self.folders];
	NSInteger position = MIN(MAX(self.mainListPosition, 0), (NSInteger)self.folders.count);
	[combined insertObject:[NSNull null] atIndex:(NSUInteger)position];
	return combined;
}

- (void)adoptCombinedListRows:(NSArray *)combined {
	NSMutableArray *ordered = [NSMutableArray array];
	NSInteger position = 0;
	for (id entry in combined) {
		if (entry == [NSNull null])
			position = (NSInteger)ordered.count;
		else
			[ordered addObject:entry];
	}
	self.folders = ordered;
	self.mainListPosition = position;
}

- (void)commitOrder {
	if (!self.orderDirty || self.folders.count == 0)
		return;
	self.orderDirty = NO;
	NSMutableArray *ids = [NSMutableArray array];
	for (NSDictionary *folder in self.folders) {
		NSNumber *identifier = folder[@"id"];
		if ([identifier isKindOfClass:[NSNumber class]])
			[ids addObject:identifier];
	}
	NSInteger position = MIN(MAX(self.mainListPosition, 0), (NSInteger)ids.count);
	__weak typeof(self) weakSelf = self;
	[TGFolderService reorderFolders:ids mainListPosition:position completion:^(TDError *error) {
		TGFolderListViewController *strongSelf = weakSelf;
		if (!strongSelf || !error)
			return;
		[strongSelf loadFolders];
		if (strongSelf.view.window) {
			[TGSnackbar showInView:strongSelf.view
							  text:TGFriendlyErrorText(error.message,
									   TGStr_ChatList_Context_PinFailed())
						   seconds:2
						  onCommit:nil];
		}
	}];
}

- (void)folderTagsChanged:(BOOL)enabled {
	__weak typeof(self) weakSelf = self;
	[TGFolderService toggleFolderTagsEnabled:enabled completion:^(TDError *error) {
		if (!error)
			return;
		TGFolderListViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf reloadModelsAndRefresh];
		[TGSnackbar showInView:strongSelf.view
						  text:TGStr_Toast_CouldNotChangeFolderTags()
					   seconds:2
					  onCommit:nil];
	}];
}

- (void)openFolder:(NSInteger)identifier {
	TGFolderEditorViewController *editor = [[TGFolderEditorViewController alloc] initWithFolderId:identifier];
	[self.navigationController pushViewController:editor animated:YES];
}

- (void)newFolderTapped {
	if ([self folderLimitReached]) {
		[TGFolderSupport showFolderLimitAlertForLimit:self.folderLimit];
		return;
	}
	TGFolderEditorViewController *editor = [[TGFolderEditorViewController alloc] initWithFolderId:0];
	[self.navigationController pushViewController:editor animated:YES];
}

- (void)confirmDeleteFolderWithIdentifier:(NSNumber *)identifier {
	NSInteger index = [self indexOfFolderWithIdentifier:identifier];
	if (index < 0)
		return;
	NSString *title = self.folders[(NSUInteger)index][@"title"];
	__weak typeof(self) weakSelf = self;
	TGAlertView *alert = [[TGAlertView alloc]
			initWithTitle:TGStr_ChatList_RemoveFolderConfirmationTitle([title isKindOfClass:[NSString class]] ? title : @"this folder")
				  message:TGStr_ChatList_RemoveFolderConfirmation()
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:@[ TGStr_Common_Delete() ]
		  completionBlock:^(bool okPressed) {
			  TGFolderListViewController *strongSelf = weakSelf;
			  if (!okPressed || !strongSelf)
				  return;
			  [strongSelf deleteFolderWithIdentifier:identifier];
		  }];
	alert.destructive = YES;
	[alert show];
}

- (void)deleteFolderWithIdentifier:(NSNumber *)identifier {
	__weak typeof(self) weakSelf = self;
	CGRect rect = [self rectForRowWithIdentifier:[NSString stringWithFormat:@"folders_folder.%@", identifier]];
	[TGFolderSupport offerToLeaveChatsForFolder:identifier.integerValue fromRect:rect inView:self.tableView completion:^(NSArray *leaveChatIds, TDError *offerError) {
		TGFolderListViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (offerError) {
			[TGFolderSupport showFolderErrorAlert:offerError];
			return;
		}
		[TGFolderService deleteFolder:identifier.integerValue leavingChats:leaveChatIds completion:^(TDError *error) {
			TGFolderListViewController *innerSelf = weakSelf;
			if (!innerSelf)
				return;
			if (error) {
				TGAlertView *errorAlert = [[TGAlertView alloc]
						initWithTitle:@""
							  message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())
					cancelButtonTitle:TGStr_Common_OK()
						okButtonTitle:nil
					  completionBlock:nil];
				[errorAlert show];
				return;
			}
			NSInteger currentIndex = [innerSelf indexOfFolderWithIdentifier:identifier];
			if (currentIndex >= 0)
				[innerSelf.folders removeObjectAtIndex:(NSUInteger)currentIndex];
			[innerSelf.counts removeObjectForKey:identifier];
			if (innerSelf.mainListPosition > (NSInteger)innerSelf.folders.count)
				innerSelf.mainListPosition = (NSInteger)innerSelf.folders.count;
			[innerSelf reloadModelsAndRefresh];
			if (innerSelf.folders.count == 0)
				[innerSelf showStatus:TGStr_Folders_NoFoldersYet()];
		}];
	}];
}

#pragma mark - the screen

- (NSArray *)folderModels {
	NSMutableArray *models = [NSMutableArray array];
	for (id entry in [self combinedListRows]) {
		if (entry == [NSNull null]) {
			[models addObject:@{@"key": @"all"}];
			continue;
		}
		NSDictionary *folder = entry;
		NSNumber *identifier = folder[@"id"];
		NSMutableDictionary *model = [NSMutableDictionary dictionaryWithDictionary:folder];
		model[@"key"] = [NSString stringWithFormat:@"folder.%@", identifier];
		NSString *icon = self.icons[identifier];
		if (icon.length)
			model[@"icon"] = icon;
		NSNumber *count = self.counts[identifier];
		if (count)
			model[@"count"] = count;
		[models addObject:model];
	}
	return models;
}

- (NSArray *)actionModels {
	return @[
		@{@"key": @"new"},
		@{@"key": @"tags", @"value": @([TGFolderService folderTagsEnabled])},
	];
}

- (NSArray *)recommendedModels {
	NSMutableArray *models = [NSMutableArray array];
	for (TDRecommendedChatFolder *entry in self.recommended) {
		NSString *name = entry.folder.name.text.text;
		if (!name.length)
			name = TGStr_ChatListFolder_DefaultTitle();
		[models addObject:@{@"key": [NSString stringWithFormat:@"recommended.%p", entry],
			@"title": name, @"icon": (entry.folder.icon.name ?: @""), @"entry": entry}];
	}
	return models;
}

- (void)reloadModelsAndRefresh {
	self.list.foldersModels = [self folderModels];
	self.list.actionsModels = [self actionModels];
	self.list.recommendedModels = [self recommendedModels];
	[self refreshScreen];
}

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion {
	completion(@{@"folders": [self folderModels], @"actions": [self actionModels], @"recommended": [self recommendedModels]}, nil);
}

- (BOOL)hasRecommended {
	return self.recommended.count > 0;
}

- (NSString *)listFooter {
	NSString *base = TGStr_ChatListFolder_ListSectionInfo();
	if (self.folderLimit > 0)
		return TGStr_ChatListFolder_ListSectionInfoWithCountFormat(base, (int)self.folders.count, (int)self.folderLimit);
	return base;
}

- (void)moveFrom:(NSInteger)from to:(NSInteger)to {
	NSMutableArray *combined = [self combinedListRows];
	if (from < 0 || from >= (NSInteger)combined.count)
		return;
	id entry = combined[(NSUInteger)from];
	[combined removeObjectAtIndex:(NSUInteger)from];
	NSInteger target = MIN(MAX(to, 0), (NSInteger)combined.count);
	[combined insertObject:entry atIndex:(NSUInteger)target];
	[self adoptCombinedListRows:combined];
	self.orderDirty = YES;
	[self reloadModelsAndRefresh];
}

- (void)selectFoldersModel:(NSDictionary *)model {
	NSNumber *identifier = [model objectForKey:@"id"];
	if ([identifier isKindOfClass:[NSNumber class]])
		[self openFolder:identifier.integerValue];
}

- (void)removeFoldersModel:(NSDictionary *)model {
	NSNumber *identifier = [model objectForKey:@"id"];
	if ([identifier isKindOfClass:[NSNumber class]])
		[self confirmDeleteFolderWithIdentifier:identifier];
}

- (void)setFoldersModel:(NSDictionary *)model on:(BOOL)on {
}

- (void)selectActionsModel:(NSDictionary *)model {
	if ([TGFolderListRowKey(model) isEqualToString:@"new"])
		[self newFolderTapped];
}

- (void)removeActionsModel:(NSDictionary *)model {
}

- (void)setActionsModel:(NSDictionary *)model on:(BOOL)on {
	if ([TGFolderListRowKey(model) isEqualToString:@"tags"])
		[self folderTagsChanged:on];
}

- (void)selectRecommendedModel:(NSDictionary *)model {
	[self addRecommendedEntry:[model objectForKey:@"entry"]];
}

- (void)removeRecommendedModel:(NSDictionary *)model {
}

- (void)setRecommendedModel:(NSDictionary *)model on:(BOOL)on {
}

#pragma mark - status label

- (void)buildStatusLabel {
	self.statusLabel = [[UILabel alloc] initWithFrame:CGRectZero];
	self.statusLabel.backgroundColor = [UIColor clearColor];
	self.statusLabel.textAlignment = NSTextAlignmentCenter;
	self.statusLabel.font = [UIFont systemFontOfSize:15];
	self.statusLabel.numberOfLines = 3;
	self.statusLabel.textColor = [[TGTheme shared] secondaryTextColour];
	self.statusLabel.userInteractionEnabled = NO;
	self.statusLabel.hidden = YES;
	[self.tableView addSubview:self.statusLabel];
}

- (void)layoutStatusLabel {
	if (!self.statusLabel || self.statusLabel.hidden)
		return;
	CGRect bounds = self.tableView.bounds;
	self.statusLabel.frame = CGRectMake(kCaptionInset,
		floor((bounds.size.height - 60) / 2), bounds.size.width - kCaptionInset * 2, 60);
	[self.tableView bringSubviewToFront:self.statusLabel];
}

- (void)showStatus:(NSString *)text {
	if (!text.length) {
		self.statusLabel.hidden = YES;
		return;
	}
	self.statusLabel.text = text;
	self.statusLabel.textColor = [[TGTheme shared] secondaryTextColour];
	self.statusLabel.hidden = NO;
	[self layoutStatusLabel];
}

@end
