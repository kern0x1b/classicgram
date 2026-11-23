#import "TGTopicInfoController.h"
#import "TGTopicInfoContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGTopicInfoController ()

@property (nonatomic, strong) id<TGTopicInfoBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGTopicInfoController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGTopicInfoBridge>)bridge {
	__block __weak TGTopicInfoController *controller = nil;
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
	__weak TGTopicInfoController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGTopicInfoController *strongSelf = weakSelf;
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
	TGTopicInfoContent *content = [self.bridge content];
	BOOL canPinMessages = [self.bridge canPinMessages];
	__weak TGTopicInfoController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Topics_TopicInfo() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	for (id<TGTopicInfoItem> item in content.detailRows) {
	    [section1 addRow:[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.rowId] title:item.title detail:item.detail copyable:NO]];
	}
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:TGStr_Topics_Info_RecentMessagesHeader() footer:nil];
	for (id<TGTopicInfoItem> item in content.recentRows) {
	    if (item.isEmpty) [section2 addRow:[[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section2_%lld", (long long)item.rowId] title:item.title subtitle:item.detail action:nil] styledWithTitleStyle:TGTableTextStyleRegular15 detailStyle:TGTableTextStyleRegular12 detailLines:1 disclosed:NO] withTitleTone:TGTableRowToneMuted]];
	    if (item.isRecent) [section2 addRow:[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section2_%lld", (long long)item.rowId] title:item.title subtitle:item.detail action:nil] styledWithTitleStyle:TGTableTextStyleRegular15 detailStyle:TGTableTextStyleRegular12 detailLines:1 disclosed:NO]];
	}
	[screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:nil footer:nil];
	[section3 addRow:[TGTableRow destructiveRowWithIdentifier:@"section3_row1" title:TGStr_Chat_PanelUnpinAllMessages() enabled:YES action:^{ [weakSelf.bridge unpinAll]; [weakSelf refreshScreen]; }]];
	if (canPinMessages) [screen addSection:section3];
	return screen;
}

@end
