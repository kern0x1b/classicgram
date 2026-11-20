#import "TGChatEventsSpamController.h"
#import "TGChatEventsSpamContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGChatEventsSpamController ()

@property (nonatomic, strong) id<TGChatEventsSpamBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGChatEventsSpamController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGChatEventsSpamBridge>)bridge {
	__block __weak TGChatEventsSpamController *controller = nil;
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
	__weak TGChatEventsSpamController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGChatEventsSpamController *strongSelf = weakSelf;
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
	TGChatEventsSpamContent *content = [self.bridge content];
	BOOL canReport = [self.bridge canReport];
	__weak TGChatEventsSpamController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Group_AdminLog_AntiSpamTitle() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorNone, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = TGStr_ReportPeer_Report();
	rightBarItem.action = ^{ [weakSelf.bridge reportPressed]; [weakSelf refreshScreen]; };
	rightBarItem.enabled = canReport;
	rightBarItem.bold = YES;
	screen.rightBarItems = @[ rightBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:TGStr_ChatEvents_RemovedByTheFilter() footer:TGStr_ChatEvents_ReportFalsePositivesFooter()];
	for (id<TGChatEventsSpamItem> item in content.entries) {
	    if (item.reportable) [section1 addRow:[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.rowId] title:item.title subtitle:item.subtitle action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] checkedWhen:item.selected]];
	    if (item.plain) [section1 addRow:[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.rowId] title:item.title subtitle:item.subtitle action:nil]];
	}
	[screen addSection:section1];
	return screen;
}

@end
