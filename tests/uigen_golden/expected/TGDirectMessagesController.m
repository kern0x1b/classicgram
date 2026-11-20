#import "TGDirectMessagesController.h"
#import "TGDirectMessagesContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGDirectMessagesController ()

@property (nonatomic, strong) id<TGDirectMessagesBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGDirectMessagesController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGDirectMessagesBridge>)bridge {
	__block __weak TGDirectMessagesController *controller = nil;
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
	__weak TGDirectMessagesController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGDirectMessagesController *strongSelf = weakSelf;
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
	TGDirectMessagesContent *content = [self.bridge content];
	NSString *screenTitle = [self.bridge screenTitle];
	__weak TGDirectMessagesController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:screenTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	section1.loading = !self.loaded && !self.loadFailed;
	section1.loadFailed = self.loadFailed;
	section1.loadingFooter = TGStr_Channel_NotificationLoading();
	section1.emptyFooter = TGStr_ChatList_MonoforumEmptyText();
	for (id<TGDirectMessagesItem> item in content.topics) {
	    [section1 addRow:[[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.position] title:item.title subtitle:item.subtitle action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleRegular12 detailLines:1 disclosed:NO] accessoryTappedWith:^(NSIndexPath *indexPath) { [weakSelf.bridge accessoryItem:item atIndexPath:indexPath]; }]];
	}
	[screen addSection:section1];
	return screen;
}

@end
