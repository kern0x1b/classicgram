#import "TGCallDetailController.h"
#import "TGCallDetailContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGCallDetailController ()

@property (nonatomic, strong) id<TGCallDetailBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGCallDetailController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGCallDetailBridge>)bridge {
	__block __weak TGCallDetailController *controller = nil;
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
	__weak TGCallDetailController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGCallDetailController *strongSelf = weakSelf;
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
	TGCallDetailContent *content = [self.bridge content];
	NSString *callsHeader = [self.bridge callsHeader];
	NSString *kindText = [self.bridge kindText];
	NSString *peerName = [self.bridge peerName];
	long long userId = [self.bridge userId];
	__weak TGCallDetailController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:peerName copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	[section1 addRow:[[TGTableRow avatarRowWithIdentifier:@"section1_row1" title:peerName subtitle:kindText userId:userId action:^{ [weakSelf.bridge openProfile]; [weakSelf refreshScreen]; }] styledWithTitleStyle:TGTableTextStyleDefault detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:YES]];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:callsHeader footer:nil];
	for (id<TGCallDetailItem> item in content.calls) {
	    if (item.missed) [section2 addRow:[[TGTableRow imageRowWithIdentifier:[NSString stringWithFormat:@"section2_%lld", (long long)item.position] title:item.title subtitle:item.dateText image:item.arrow action:nil] withTitleTone:TGTableRowToneDestructive]];
	    if (item.answered) [section2 addRow:[TGTableRow imageRowWithIdentifier:[NSString stringWithFormat:@"section2_%lld", (long long)item.position] title:item.title subtitle:item.dateText image:item.arrow action:nil]];
	}
	[screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:nil footer:nil];
	[section3 addRow:[TGTableRow actionRowWithIdentifier:@"section3_row1" title:TGStr_Conversation_Call() enabled:YES action:^{ [weakSelf.bridge confirmCall]; [weakSelf refreshScreen]; }]];
	[section3 addRow:[TGTableRow actionRowWithIdentifier:@"section3_row2" title:TGStr_UserInfo_SendMessage() enabled:YES action:^{ [weakSelf.bridge openConversation]; [weakSelf refreshScreen]; }]];
	[section3 addRow:[TGTableRow actionRowWithIdentifier:@"section3_row3" title:TGStr_ContactInfo_Title() enabled:YES action:^{ [weakSelf.bridge openProfile]; [weakSelf refreshScreen]; }]];
	[screen addSection:section3];
	return screen;
}

@end
