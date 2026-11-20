#import "TGNotificationExceptionsController.h"
#import "TGNotificationExceptionsContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGNotificationExceptionsController ()

@property (nonatomic, strong) id<TGNotificationExceptionsBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGNotificationExceptionsController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGNotificationExceptionsBridge>)bridge {
	__block __weak TGNotificationExceptionsController *controller = nil;
	self = [super initWithBuilder:^{ return [controller buildScreen]; } style:TGTableStyleGrouped];
	if (!self)
		return nil;
	controller = self;
	self.ownedBridge = bridge;
	self.bridge = bridge;
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	if (self.bridge == nil)
		[NSException raise:NSInternalInconsistencyException format:@"%@ has no bridge: pass one to initWithBridge:, or set bridge in init", NSStringFromClass([self class])];
	[self loadContent];
}

- (BOOL)canSave {
	return !self.saving && self.loaded && !self.loadFailed;
}

- (void)loadContent {
	__weak TGNotificationExceptionsController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGNotificationExceptionsController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			strongSelf.loadFailed = YES;
			[strongSelf refreshScreen];
			return;
		}
		strongSelf.loaded = YES;
		[strongSelf refreshScreen];
	}];
}

- (TGTableScreen *)buildScreen {
	TGNotificationExceptionsContent *content = [self.bridge content];
	NSString *exceptionsFooter = [self.bridge exceptionsFooter];
	BOOL isLoading = [self.bridge isLoading];
	BOOL loadFailedNotice = [self.bridge loadFailedNotice];
	NSString *screenTitle = [self.bridge screenTitle];
	__weak TGNotificationExceptionsController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:screenTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:exceptionsFooter];
	section1.loading = isLoading;
	section1.loadFailed = loadFailedNotice;
	section1.loadingFooter = TGStr_Channel_NotificationLoading();
	section1.loadFailedFooter = TGStr_Notifications_ExceptionsLoadFailed();
	section1.emptyFooter = TGStr_Notifications_ExceptionsNone();
	section1.removeAction = ^(NSInteger value) { [weakSelf.bridge removeExceptionAt:value]; };
	section1.removeTitle = TGStr_Common_Delete();
	for (id<TGNotificationExceptionsItem> item in content.exceptions) {
	    [section1 addRow:[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.chatId] title:item.title subtitle:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleSystem detailLines:1 disclosed:NO]];
	}
	[screen addSection:section1];
	return screen;
}

@end
