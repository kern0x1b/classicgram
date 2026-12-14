#import "TGQRCodeViewController.h"
#import "TGQRCodeContent.h"
#import "TGStrings.h"
#import "TGTheme.h"
#import "TGResendCountdown.h"

static const NSTimeInterval kCopiedTitleSeconds = 1.2;

@interface TGQRCodeViewController () <TGQRCodeBridge>
@property (nonatomic, copy) NSString *link;
@property (nonatomic, copy) NSString *caption;
@property (nonatomic, assign) NSInteger expiresIn;
@property (nonatomic, copy) void (^refreshLink)(void (^completion)(NSString *link, NSInteger expiresIn));
@property (nonatomic, strong) TGResendCountdown *expiryCountdown;
@property (nonatomic, assign) BOOL refreshingLink;
@property (nonatomic, assign) BOOL showsCopied;
@end

static const NSTimeInterval kQRCopyTitleRestoreDelay = 1.2;

@implementation TGQRCodeViewController

- (id)initWithLink:(NSString *)link caption:(NSString *)caption {
	return [self initWithLink:link caption:caption expiresIn:0 refreshLink:nil];
}

- (id)initWithLink:(NSString *)link
		   caption:(NSString *)caption
		 expiresIn:(NSInteger)expiresIn
	   refreshLink:(void (^)(void (^completion)(NSString *link, NSInteger expiresIn)))refreshLink {
	self = [super init];
	if (!self)
		return nil;
	self.bridge = self;
	_link = [link copy];
	_caption = [caption copy];
	_expiresIn = expiresIn;
	_refreshLink = [refreshLink copy];
	return self;
}

- (TGQRCodeContent *)content {
	TGQRCodeContent *content = [[TGQRCodeContent alloc] init];
	content.caption = self.caption;
	content.link = self.link;
	content.hasLink = self.link.length > 0;
	content.copyTitle = self.showsCopied ? TGStr_PeerInfo_QRCode_CopiedTitle() : TGStr_GroupInfo_InviteLink_CopyLink();
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	completion(nil);
	[self startExpiryCountdownIfNeeded];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
}

- (void)startExpiryCountdownIfNeeded {
	if (self.expiresIn <= 0 || !self.refreshLink || self.expiryCountdown)
		return;
	__weak typeof(self) weakSelf = self;
	TGResendCountdown *countdown = [[TGResendCountdown alloc] init];
	countdown.onFinished = ^{
		[weakSelf refreshExpiredLink];
	};
	[countdown startWithSeconds:self.expiresIn];
	self.expiryCountdown = countdown;
}

- (void)refreshExpiredLink {
	if (self.refreshingLink || !self.refreshLink)
		return;
	self.refreshingLink = YES;
	__weak typeof(self) weakSelf = self;
	self.refreshLink(^(NSString *newLink, NSInteger newExpiresIn) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.refreshingLink = NO;
		if (!newLink.length)
			return;
		strongSelf.link = newLink;
		strongSelf.expiresIn = newExpiresIn;
		[strongSelf refreshScreen];
		if (newExpiresIn > 0)
			[strongSelf.expiryCountdown startWithSeconds:newExpiresIn];
	});
}

- (void)copyLink {
	if (!self.link.length)
		return;
	[UIPasteboard generalPasteboard].string = self.link;
	self.showsCopied = YES;
	[self refreshScreen];
	[NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(restoreCopyTitle) object:nil];
	[self performSelector:@selector(restoreCopyTitle) withObject:nil afterDelay:kCopiedTitleSeconds];
}

- (void)restoreCopyTitle {
	self.showsCopied = NO;
	[self refreshScreen];
}

- (void)dealloc {
	[NSObject cancelPreviousPerformRequestsWithTarget:self];
	[self.expiryCountdown stop];
}

@end
