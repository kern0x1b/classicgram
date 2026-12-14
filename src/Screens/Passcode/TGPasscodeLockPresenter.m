#import "TGPasscodeLockPresenter.h"
#import "TGPasscodeLockViewController.h"
#import "TGPasscodeLock.h"
#import "TGNotificationCatalog.h"

static const NSTimeInterval kPasscodeScreenFadeDuration = 0.25;

@interface TGPasscodeLockPresenter ()
@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) TGPasscodeLockViewController *screen;
@property (nonatomic, weak) UIWindow *previousKeyWindow;
@property (nonatomic, weak) UIWindow *mainWindow;
@property (nonatomic, strong) id presentationObserverToken;
- (void)presentationChanged:(TGPasscodeLockPresentationChangedPayload *)payload;
@end

@implementation TGPasscodeLockPresenter

+ (instancetype)shared {
	static TGPasscodeLockPresenter *shared = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		shared = [[TGPasscodeLockPresenter alloc] init];
	});
	return shared;
}

+ (void)startWithMainWindow:(UIWindow *)mainWindow {
	TGPasscodeLockPresenter *presenter = [self shared];
	if (presenter.presentationObserverToken)
		return;
	presenter.mainWindow = mainWindow;
	presenter.presentationObserverToken = [TGPasscodeLockPresentationChanged observeOnMainQueue:
		^(TGPasscodeLockPresentationChangedPayload *payload) {
			[presenter presentationChanged:payload];
		}];
}

- (void)dealloc {
	if (self.presentationObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.presentationObserverToken];
}

- (void)presentationChanged:(TGPasscodeLockPresentationChangedPayload *)payload {
	if (payload.visible)
		[self showAskingForIt:payload.askForIt];
	else if (payload.animated)
		[self fadeOutAndHide];
	else
		[self hide];
}

- (void)showAskingForIt:(BOOL)askForIt {
	if (!self.window) {
		self.window = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
		self.window.windowLevel = UIWindowLevelAlert;
		self.window.backgroundColor = [UIColor blackColor];
		self.window.opaque = YES;
	}
	TGPasscodeLock *lock = [TGPasscodeLock shared];
	if (!self.screen || self.screen.simple != [lock isSimple]) {
		TGPasscodeLockViewController *screen = [[TGPasscodeLockViewController alloc] init];
		screen.simple = [lock isSimple];
		screen.verify = ^BOOL(NSString *passcode) {
			return [[TGPasscodeLock shared] attemptUnlock:passcode];
		};
		screen.lockoutRemaining = ^NSTimeInterval(void) {
			return [[TGPasscodeLock shared] lockoutRemainingSeconds];
		};
		screen.onUnlock = ^{
			[[TGPasscodeLock shared] finishUnlock];
		};
		self.screen = screen;
		self.window.rootViewController = screen;
	}

	if (self.window.hidden) {
		UIWindow *key = [UIApplication sharedApplication].keyWindow;
		if (key != self.window)
			self.previousKeyWindow = key;
		[key endEditing:YES];
		self.window.alpha = 1.0f;
		self.window.hidden = NO;
	}
	if (askForIt)
		[self.window makeKeyAndVisible];
	[self.screen reset];
}

- (void)hide {
	if (!self.window || self.window.hidden)
		return;
	[self.window endEditing:YES];
	self.window.hidden = YES;
	UIWindow *previous = self.previousKeyWindow
		?: self.mainWindow;
	[previous makeKeyAndVisible];
}

- (void)fadeOutAndHide {
	[self.window endEditing:YES];
	__weak typeof(self) weakSelf = self;
	[UIView animateWithDuration:kPasscodeScreenFadeDuration animations:^{
		weakSelf.window.alpha = 0.0f;
	} completion:^(__unused BOOL finished) {
		[weakSelf hide];
		weakSelf.window.alpha = 1.0f;
		[[TGPasscodeLock shared] didFinishUnlockAnimation];
	}];
}

@end
