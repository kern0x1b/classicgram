#import "TGFrozenAccountViewController.h"
#import "TGFrozenAccountDataSource.h"
#import "TGFrozenAccountScreen.h"
#import "TGClient.h"
#import "TGClient+Account.h"
#import "TGIcons.h"
#import "TGLocalization.h"
#import "TGStrings.h"

@interface TGFrozenAccountViewController ()
@property (nonatomic, strong) TGFrozenAccountDataSource *source;
@end

@implementation TGFrozenAccountViewController

- (instancetype)init {
	TGFrozenAccountDataSource *source = [[TGFrozenAccountDataSource alloc] init];
	self = [super initWithBuilder:^{ return TGFrozenAccountScreenBuild(source); }];
	if (self) {
		self.source = source;
		source.controller = self;
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];

	self.navigationItem.leftBarButtonItem = [TGIcons headerBarButtonItemWithTitle:TGStr_Common_Done() bold:YES
									   target:self
									   action:@selector(doneTapped)];

	__weak typeof(self) weakSelf = self;
	self.frozenStateObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:TGFreezeStateDidChangeNotification
					object:nil
					 queue:nil
				usingBlock:^(NSNotification *note) {
					(void)note;
					__strong typeof(weakSelf) strongSelf = weakSelf;
					if (!strongSelf)
						return;
					[strongSelf frozenStateChanged];
				}];
}

- (void)dealloc {
	if (_frozenStateObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_frozenStateObserverToken];
}

- (void)frozenStateChanged {
	if (![[TGClient shared] frozen]) {
		[self dismissViewControllerAnimated:YES completion:nil];
		return;
	}
	[self.source refreshAppealFooterText];
	[self refreshScreen];
}

- (void)doneTapped {
	[self dismissViewControllerAnimated:YES completion:nil];
}

@end
