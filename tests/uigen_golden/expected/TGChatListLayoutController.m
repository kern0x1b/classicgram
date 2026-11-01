#import "TGChatListLayoutController.h"
#import "TGChatListLayoutContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGChatListLayoutController ()

@property (nonatomic, strong) id<TGChatListLayoutBridge> bridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGChatListLayoutController

- (instancetype)initWithBridge:(id<TGChatListLayoutBridge>)bridge {
	__block __weak TGChatListLayoutController *controller = nil;
	self = [super initWithBuilder:^{ return [controller buildScreen]; } style:TGTableStyleGrouped];
	if (!self)
		return nil;
	controller = self;
	_bridge = bridge;
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self loadContent];
}

- (BOOL)canSave {
	return !self.saving && self.loaded && !self.loadFailed;
}

- (void)loadContent {
	__weak TGChatListLayoutController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGChatListLayoutController *strongSelf = weakSelf;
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
	TGChatListLayoutContent *content = [self.bridge content];
	__weak TGChatListLayoutController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Settings_ChatList() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:TGStr_ChatSettings_ChatListLayoutFooter()];
	for (id<TGChatListLayoutItem> item in content.layouts) {
	    [section1 addRow:[[[[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section1_%@", item.layoutId] title:item.title detail:nil copyable:NO] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleSystem detailLines:1 disclosed:NO] checkedWhen:item.selected]];
	}
	[screen addSection:section1];
	return screen;
}

@end
