#import "TGSavedMessagesViewController.h"
#import "TGNotificationCatalog.h"

#import "TGClient.h"
#import "TGClient+SavedMessages.h"
#import "TGSavedMessagesDataSource.h"
#import "TGSavedMessagesListBridge.h"
#import "TGTheme.h"
#import "TGMessageService.h"

@interface TGSavedMessagesViewController ()

@property (nonatomic, strong) id themeChangedObserverToken;
@property (nonatomic, strong) TGSavedMessagesDataSource *source;

@end

@implementation TGSavedMessagesViewController

- (instancetype)init {
	TGSavedMessagesListBridge *list = [[TGSavedMessagesListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		_source = [[TGSavedMessagesDataSource alloc] init];
		_source.controller = self;
		_source.list = list;
		list.handler = _source;
	}
	return self;
}

- (void)dealloc {
	if (self.themeChangedObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.themeChangedObserverToken];
	[TGMessageService setSavedMessagesTopicsChangedHandler:nil];
}

- (void)viewDidLoad {
	[super viewDidLoad];

	__weak typeof(self) weakSelf = self;
	self.themeChangedObserverToken = [TGThemeChanged observe:^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf themeChanged];
	}];

	[self.source start];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[self.source willAppear];
}

- (void)viewWillDisappear:(BOOL)animated {
	[super viewWillDisappear:animated];
	[self.source didDisappear];
}

- (void)viewDidDisappear:(BOOL)animated {
	[super viewDidDisappear:animated];

	UINavigationController *nav = self.navigationController;
	if (nav && [nav.viewControllers containsObject:self])
		return;
	[self.source resetCaches];
}

- (void)themeChanged {
	self.tableView.backgroundColor = [[TGTheme shared] listBackgroundColour];
	self.tableView.separatorColor = [[TGTheme shared] separatorColour];
	[self.tableView reloadData];
}

@end
