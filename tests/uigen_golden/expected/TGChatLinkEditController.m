#import "TGChatLinkEditController.h"
#import "TGChatLinkEditContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGChatLinkEditController ()

@property (nonatomic, strong) id<TGChatLinkEditBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGChatLinkEditController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGChatLinkEditBridge>)bridge {
	__block __weak TGChatLinkEditController *controller = nil;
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
	__weak TGChatLinkEditController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGChatLinkEditController *strongSelf = weakSelf;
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
	TGChatLinkEditContent *content = [self.bridge content];
	NSString *bodyText = [self.bridge bodyText];
	NSString *linkName = [self.bridge linkName];
	NSString *nameDetail = [self.bridge nameDetail];
	NSString *nameMessage = [self.bridge nameMessage];
	__weak TGChatLinkEditController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Business_Links_EditLinkTitle() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = TGStr_Common_Save();
	rightBarItem.action = ^{ [weakSelf.bridge save]; [weakSelf refreshScreen]; };
	rightBarItem.enabled = [self canSave];
	rightBarItem.bold = YES;
	screen.rightBarItems = @[ rightBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:TGStr_Business_Links_PreviewText()];
	[section1 addRow:[TGTableRow disclosureRowWithIdentifier:@"section1_row1" title:TGStr_Business_Links_LinkNameTitle() detail:nameDetail action:^{ [weakSelf.screen promptWithTitle:TGStr_Business_Links_LinkNameTitle() message:nameMessage placeholder:nil keyboard:TGTableKeyboardText initial:linkName button:TGStr_Common_Save() perform:^(NSString *value) { [weakSelf.bridge setLinkName:value completion:^(BOOL success) { [weakSelf.screen finishRequestWithSuccess:success successPolicy:TGTableRequestPolicyReload failurePolicy:TGTableRequestPolicyNone errorText:nil]; }]; }]; }]];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:nil footer:nil];
	[section2 addRow:[[TGTableRow textRowWithIdentifier:@"section2_row1" title:nil text:bodyText placeholder:TGStr_Chat_Placeholder_BusinessLinkPreset() numeric:NO secure:NO changed:^(NSString *text) { [weakSelf.bridge bodyChanged:text]; }] multilineWhen:YES]];
	[screen addSection:section2];
	return screen;
}

@end
