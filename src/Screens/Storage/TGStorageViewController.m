#import "TGStorageViewController.h"
#import "TGStorageInternal.h"
#import "TGStorageListBridge.h"
#import "TGTheme.h"

@implementation TGStorageViewController

- (instancetype)init {
	TGStorageListBridge *list = [[TGStorageListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
	}
	return self;
}

- (void)dealloc {
	[NSObject cancelPreviousPerformRequestsWithTarget:self];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
	[self appear];
}

@end
