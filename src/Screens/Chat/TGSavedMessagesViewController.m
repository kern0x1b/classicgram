#import "TGSavedMessagesViewController.h"

#import "TGClient.h"
#import "TGClient+SavedMessages.h"
#import "TGSavedMessagesDataSource.h"
#import "TGSavedMessagesScreen.h"
#import "TGTheme.h"

@interface TGSavedMessagesViewController ()

@property (nonatomic, strong) TGSavedMessagesDataSource *source;
@property (nonatomic, strong) id themeChangedObserverToken;

@end

@implementation TGSavedMessagesViewController

- (instancetype)init {
	TGSavedMessagesDataSource *source = [[TGSavedMessagesDataSource alloc] init];
	self = [super initWithBuilder:^{ return TGSavedMessagesScreenBuild(source); } style:TGSavedMessagesScreenStyle()];
	if (self) {
		self.source = source;
		source.controller = self;
	}
	return self;
}

- (void)dealloc {
	if (self.themeChangedObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.themeChangedObserverToken];
	[[TGClient shared] setSavedMessagesTopicsChangedHandler:nil];
}

- (void)viewDidLoad {
	[super viewDidLoad];

	__weak typeof(self) weakSelf = self;
	self.themeChangedObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:TGThemeChangedNotification
					object:nil
					 queue:nil
				usingBlock:^(NSNotification *note) {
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
