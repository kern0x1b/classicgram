#import "TGSavedMessagesTagFilterController.h"
#import "TGSavedMessagesTagFilterContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGSavedMessagesTagFilterController ()

@property (nonatomic, strong) id<TGSavedMessagesTagFilterBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGSavedMessagesTagFilterController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGSavedMessagesTagFilterBridge>)bridge {
	__block __weak TGSavedMessagesTagFilterController *controller = nil;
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
	__weak TGSavedMessagesTagFilterController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGSavedMessagesTagFilterController *strongSelf = weakSelf;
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
	TGSavedMessagesTagFilterContent *content = [self.bridge content];
	BOOL canLoadMore = [self.bridge canLoadMore];
	NSString *screenTitle = [self.bridge screenTitle];
	__weak TGSavedMessagesTagFilterController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:screenTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 52)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	section1.hasMore = canLoadMore;
	section1.loadMoreAction = ^{ [weakSelf.bridge loadMoreMessages]; };
	for (id<TGSavedMessagesTagFilterItem> item in content.messages) {
	    [section1 addRow:[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.position] title:item.title subtitle:item.subtitle action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] styledWithTitleStyle:TGTableTextStyleRegular15 detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:NO]];
	}
	[screen addSection:section1];
	return screen;
}

@end
