#import "TGFolderListViewController.h"
#import "TDError.h"
#import "TGFolderListScreen.h"
#import "TGFolderSupport.h"
#import "TGFolderEditorViewController.h"
#import "TGFolderChatCount.h"
#import "TGFriendlyError.h"
#import "TGClient.h"
#import "TGClient+ChatList.h"
#import "TGClient+Premium.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTheme.h"
#import "TGAlertView.h"
#import "TGSnackbar.h"
#import "TGTableRow.h"

static const CGFloat kCaptionInset = 20.0f;

@interface TGFolderListViewController () <TGFolderListScreenSource>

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
	__block __weak TGFolderListViewController *source = nil;
	self = [super initWithBuilder:^{ return TGFolderListScreenBuild(source); } style:TGFolderListScreenStyle()];
	if (!self)
		return nil;
	source = self;
	_folders = [NSMutableArray array];
	_counts = [NSMutableDictionary dictionary];
	_icons = [NSMutableDictionary dictionary];
	_recommended = [NSArray array];
	_mainListPosition = [TGClient shared].mainChatListPosition;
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
	self.foldersDidChangeObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:TGChatFoldersDidChangeNotification
					object:nil
					 queue:nil
				usingBlock:^(NSNotification *note) {
					__strong typeof(weakSelf) strongSelf = weakSelf;
					if (!strongSelf)
						return;
					[strongSelf foldersDidChange];
				}];
	self.chatsDidChangeObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:TGChatsDidChangeNotification
					object:nil
					 queue:[NSOperationQueue mainQueue]
				usingBlock:^(NSNotification *note) {
					__strong typeof(weakSelf) strongSelf = weakSelf;
					if (strongSelf)
						[strongSelf refreshCounts];
				}];
	self.archivedChatsDidChangeObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:TGArchivedChatsDidChangeNotification
					object:nil
					 queue:[NSOperationQueue mainQueue]
				usingBlock:^(NSNotification *note) {
					__strong typeof(weakSelf) strongSelf = weakSelf;
					if (strongSelf)
						[strongSelf refreshCounts];
				}];
	[[TGClient shared] beginObservingFolderChanges];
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
	NSArray *known = [TGClient shared].folders;
	if (![known isKindOfClass:[NSArray class]])
		known = nil;
	[self.folders removeAllObjects];
	for (NSDictionary *folder in known) {
		if ([folder isKindOfClass:[NSDictionary class]] && folder[@"id"])
			[self.folders addObject:folder];
	}
	if (!self.orderDirty)
		self.mainListPosition = [TGClient shared].mainChatListPosition;
	if (self.mainListPosition > (NSInteger)self.folders.count)
		self.mainListPosition = (NSInteger)self.folders.count;

	if (![TGClient shared].available && self.folders.count == 0)
		[self showStatus:TGStr_Folders_NotConnected()];
	else if (self.folders.count == 0)
		[self showStatus:TGStr_Folders_NoFoldersYet()];
	else
		[self showStatus:nil];

	[self refreshScreen];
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
		[[TGClient shared] folderWithId:identifier.integerValue
							 completion:^(NSDictionary *definition, TDError *error) {
								 if (error || ![definition isKindOfClass:[NSDictionary class]])
									 return;
								 NSString *icon = definition[@"icon"];
								 if ([icon isKindOfClass:[NSString class]] && icon.length)
									 weakSelf.icons[identifier] = icon;
								 [[TGClient shared] chatCountForFolder:definition completion:^(NSInteger count, TDError *countError) {
									 TGFolderListViewController *strongSelf = weakSelf;
									 if (!strongSelf || countError)
										 return;
									 if (!TGFolderChatCountIsTrustworthy(count,
											 [[TGClient shared] chatListsAreLoaded]))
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
		[strongSelf refreshScreen];
	});
}

- (void)loadRecommended {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] recommendedFoldersWithCompletion:^(NSArray *entries, TDError *error) {
		TGFolderListViewController *strongSelf = weakSelf;
		if (!strongSelf || error)
			return;
		NSMutableArray *kept = [NSMutableArray array];
		if ([entries isKindOfClass:[NSArray class]]) {
			for (NSDictionary *entry in entries) {
				if (![entry isKindOfClass:[NSDictionary class]])
					continue;
				if (![entry[@"folder"] isKindOfClass:[NSDictionary class]])
					continue;
				[kept addObject:entry];
			}
		}
		if (kept.count == strongSelf.recommended.count && [kept isEqualToArray:strongSelf.recommended])
			return;
		strongSelf.recommended = kept;
		[strongSelf refreshScreen];
	}];
}

- (void)addRecommendedAtIndex:(NSInteger)index {
	if (index < 0 || index >= (NSInteger)self.recommended.count)
		return;
	if ([self folderLimitReached]) {
		[TGFolderSupport showFolderLimitAlertForLimit:self.folderLimit];
		return;
	}
	NSDictionary *entry = self.recommended[(NSUInteger)index];
	NSMutableDictionary *definition = [entry[@"folder"] mutableCopy];
	[definition removeObjectForKey:@"id"];
	NSString *title = entry[@"title"];
	if ([title isKindOfClass:[NSString class]] && title.length)
		definition[@"title"] = title;
	NSString *icon = entry[@"icon"];
	if ([icon isKindOfClass:[NSString class]] && icon.length)
		definition[@"icon"] = icon;

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] saveFolder:definition completion:^(NSInteger savedId, TDError *error) {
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
	[[TGClient shared] effectivePremiumLimit:@"chatFolderCount"
								  completion:^(NSInteger value, TDError *error) {
									  TGFolderListViewController *strongSelf = weakSelf;
									  if (!strongSelf || error != nil || value <= 0 || strongSelf.folderLimit == value)
										  return;
									  strongSelf.folderLimit = value;
									  [strongSelf refreshScreen];
								  }];
}

- (BOOL)folderLimitReached {
	NSArray *known = [TGClient shared].folders;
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
	[[TGClient shared] reorderFolders:ids mainListPosition:position completion:^(TDError *error) {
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
	[[TGClient shared] toggleFolderTagsEnabled:enabled completion:^(TDError *error) {
		if (!error)
			return;
		TGFolderListViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf.tableView reloadData];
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
	[alert show];
}

- (void)deleteFolderWithIdentifier:(NSNumber *)identifier {
	__weak typeof(self) weakSelf = self;
	[TGFolderSupport offerToLeaveChatsForFolder:identifier.integerValue completion:^(NSArray *leaveChatIds, TDError *offerError) {
		TGFolderListViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (offerError) {
			[TGFolderSupport showFolderErrorAlert:offerError];
			return;
		}
		[[TGClient shared] deleteFolder:identifier.integerValue leavingChats:leaveChatIds completion:^(TDError *error) {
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
			[innerSelf refreshScreen];
			if (innerSelf.folders.count == 0)
				[innerSelf showStatus:TGStr_Folders_NoFoldersYet()];
		}];
	}];
}

#pragma mark - the screen

- (NSArray *)folderRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	for (id entry in [self combinedListRows]) {
		if (entry == [NSNull null]) {
			[rows addObject:[TGTableRow valueRowWithIdentifier:@"folders.all"
														 title:TGStr_HashtagSearch_AllChats()
														detail:nil
													  copyable:NO]];
			continue;
		}
		NSNumber *identifier = entry[@"id"];
		NSString *title = entry[@"title"];
		if (![title isKindOfClass:[NSString class]] || !title.length)
			title = TGStr_ChatListFolder_DefaultTitle();
		NSString *glyph = [TGFolderSupport glyphForIconName:self.icons[identifier]];
		NSNumber *count = self.counts[identifier];
		NSString *detail = count ? TGStr_FolderLinkPreview_TextAddChatsCount(count.integerValue) : nil;
		TGTableRow *row = [TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"folder.%@", identifier]
															title:(glyph ? [NSString stringWithFormat:@"%@  %@", glyph, title] : title)
														   detail:detail
														   action:^{
															   [weakSelf openFolder:identifier.integerValue];
														   }];
		row.removeTitle = TGStr_Common_Delete();
		row.removeAction = ^{
			[weakSelf confirmDeleteFolderWithIdentifier:identifier];
		};
		[rows addObject:row];
	}
	return rows;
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
}

- (NSArray *)actionRows {
	__weak typeof(self) weakSelf = self;
	TGTableRow *newFolder = [TGTableRow actionRowWithIdentifier:@"folders.new"
														  title:TGStr_ChatListFolderSettings_NewFolder()
														enabled:YES
														 action:^{
															 [weakSelf newFolderTapped];
														 }];
	TGTableRow *tags = [TGTableRow switchRowWithIdentifier:@"folders.tags"
													 title:TGStr_Premium_FolderTags()
														on:[TGClient shared].folderTagsEnabled
												   changed:^(BOOL on) {
													   [weakSelf folderTagsChanged:on];
												   }];
	return @[ newFolder, tags ];
}

- (NSString *)listFooter {
	NSString *base = TGStr_ChatListFolder_ListSectionInfo();
	if (self.folderLimit > 0)
		return TGStr_ChatListFolder_ListSectionInfoWithCountFormat(base, (int)self.folders.count, (int)self.folderLimit);
	return base;
}

- (NSArray *)recommendedRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	for (NSInteger index = 0; index < (NSInteger)self.recommended.count; index++) {
		NSDictionary *entry = self.recommended[(NSUInteger)index];
		NSString *title = entry[@"title"];
		if (![title isKindOfClass:[NSString class]] || !title.length)
			title = TGStr_ChatListFolder_DefaultTitle();
		NSString *glyph = [TGFolderSupport glyphForIconName:entry[@"icon"]];
		TGTableRow *row = [TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"recommended.%ld", (long)index]
													   title:(glyph ? [NSString stringWithFormat:@"%@  %@", glyph, title] : title)
													  detail:TGStr_Contacts_AddContact()
													copyable:NO];
		row.action = ^{
			[weakSelf addRecommendedAtIndex:index];
		};
		[rows addObject:row];
	}
	return rows;
}

- (BOOL)hasRecommended {
	return self.recommended.count > 0;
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
