#import "TGQuickReplyListController.h"
#import "TGQuickReplyListContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGQuickReplyListController ()

@property (nonatomic, strong) id<TGQuickReplyListBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGQuickReplyListController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGQuickReplyListBridge>)bridge {
	__block __weak TGQuickReplyListController *controller = nil;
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
	__weak TGQuickReplyListController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGQuickReplyListController *strongSelf = weakSelf;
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
	TGQuickReplyListContent *content = [self.bridge content];
	__weak TGQuickReplyListController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Premium_Business_Replies_Title() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 52)];
	screen.editable = YES;
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	section1.loading = !self.loaded && !self.loadFailed;
	section1.loadFailed = self.loadFailed;
	section1.emptyFooter = TGStr_QuickReplies_EmptyState_Text();
	section1.removeAction = ^(NSInteger value) { [weakSelf.bridge deleteShortcutAt:value]; };
	section1.removeTitle = TGStr_Common_Delete();
	section1.reorderAction = ^(NSInteger from, NSInteger to) { [weakSelf.bridge moveFrom:from to:to]; };
	for (id<TGQuickReplyListItem> item in content.shortcuts) {
	    [section1 addRow:[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.position] title:item.title subtitle:item.subtitle action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] accessoryTappedWith:^(NSIndexPath *indexPath) { [weakSelf.bridge accessoryItem:item atIndexPath:indexPath]; }]];
	}
	[screen addSection:section1];
	return screen;
}

@end
