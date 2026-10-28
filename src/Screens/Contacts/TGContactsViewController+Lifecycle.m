#import "TDError.h"
#import "TGContactsViewControllerInternal.h"
#import "TGContactsService.h"
#import "TGTheme.h"

@implementation TGContactsViewController (Lifecycle)

- (void)viewDidLoad {
	[super viewDidLoad];
	[self applyAddBarItem];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
	[self buildOverscrollView];
	[self buildTableBackground];
	self.tableView.tableFooterView = [[UIView alloc] init];

	__weak typeof(self) weakSelf = self;
	self.userStatusChangedObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:[TGContactsService userStatusDidChangeNotificationName]
					object:nil
					 queue:nil
				usingBlock:^(NSNotification *note) {
					__strong typeof(weakSelf) strongSelf = weakSelf;
					if (!strongSelf)
						return;
					[strongSelf userStatusChanged:note];
				}];
	self.addressBookOrderMayHaveChangedObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:UIApplicationWillEnterForegroundNotification
					object:nil
					 queue:nil
				usingBlock:^(NSNotification *note) {
					__strong typeof(weakSelf) strongSelf = weakSelf;
					if (!strongSelf)
						return;
					[strongSelf addressBookOrderMayHaveChanged];
				}];
	self.contactsDidChangeObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:[TGContactsService contactsDidChangeNotificationName]
					object:nil
					 queue:nil
				usingBlock:^(NSNotification *note) {
					__strong typeof(weakSelf) strongSelf = weakSelf;
					if (!strongSelf)
						return;
					[strongSelf reloadContactList];
				}];
	[self startObservingAddressBookExternalChanges];

	[self updatePhonebookAccess];
	[self loadInitialContactData];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[self updatePhonebookAccess];
	if (!self.users.count)
		[self reloadContactList];
	if (!self.pickerMode && ![self phonebookAccessDenied] && ![self phonebookAccessUndetermined])
		[self startAddressBookImport];
}

- (void)reloadContactList {
	__weak typeof(self) weakSelf = self;
	[TGContactsService contactsWithCompletion:^(NSArray *users, TDError *error) {
		TGContactsViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (![users isKindOfClass:NSArray.class]) {
			if ([strongSelf respondsToSelector:@selector(refreshControl)])
				[strongSelf.refreshControl endRefreshing];
			return;
		}
		strongSelf.loaded = YES;
		strongSelf.users = users;
		strongSelf.serverUsers = nil;
		strongSelf.serverQuery = nil;
		[strongSelf updatePhonebookAccess];
		[strongSelf refreshTable];
		[strongSelf fetchMissingPhotos];
		if (!strongSelf.pickerMode) {
			[strongSelf reloadCloseFriends];
			[strongSelf reloadImportedCount];
		}
		if ([strongSelf respondsToSelector:@selector(refreshControl)])
			[strongSelf.refreshControl endRefreshing];
	}];
}

- (void)loadInitialContactData {
	[self refreshTable];
	[self reloadContactList];
	if (!self.pickerMode) {
		[self reloadCloseFriends];
		[self reloadImportedCount];
		[self reloadContactLink];
		[self reloadMyUsernames];
	}
}

- (void)didReceiveMemoryWarning {
	[super didReceiveMemoryWarning];
	[self.photos removeAllObjects];
	[self.initialsAvatars removeAllObjects];
}

@end
