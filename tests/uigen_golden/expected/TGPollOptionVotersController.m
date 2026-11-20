#import "TGPollOptionVotersController.h"
#import "TGPollOptionVotersContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGPollOptionVotersController ()

@property (nonatomic, strong) id<TGPollOptionVotersBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGPollOptionVotersController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGPollOptionVotersBridge>)bridge {
	__block __weak TGPollOptionVotersController *controller = nil;
	self = [super initWithBuilder:^{ return [controller buildScreen]; } style:TGTableStylePlain];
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
	__weak TGPollOptionVotersController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGPollOptionVotersController *strongSelf = weakSelf;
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
	TGPollOptionVotersContent *content = [self.bridge content];
	BOOL canLoadMore = [self.bridge canLoadMore];
	BOOL didFail = [self.bridge didFail];
	BOOL isLoading = [self.bridge isLoading];
	NSString *screenTitle = [self.bridge screenTitle];
	__weak TGPollOptionVotersController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:screenTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 52)];
	screen.refreshAction = ^{ [weakSelf.bridge loadFirstPage]; [weakSelf refreshScreen]; };
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	section1.loading = isLoading;
	section1.loadFailed = didFail;
	section1.loadingFooter = TGStr_Channel_NotificationLoading();
	section1.loadFailedFooter = TGStr_Chat_CouldNotLoadVoters();
	section1.emptyFooter = TGStr_Chat_NoneYet();
	section1.hasMore = canLoadMore;
	section1.loadMoreAction = ^{ [weakSelf.bridge loadMoreVoters]; };
	for (id<TGPollOptionVotersItem> item in content.voters) {
	    if (item.isUser) [section1 addRow:[TGTableRow avatarRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.position] title:item.title subtitle:nil userId:item.userId action:nil]];
	    if (item.isChat) [section1 addRow:[TGTableRow chatAvatarRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.position] title:item.title subtitle:nil chatId:item.chatId action:nil]];
	}
	[screen addSection:section1];
	return screen;
}

@end
