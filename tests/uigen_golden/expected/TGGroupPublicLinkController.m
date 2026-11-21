#import "TGGroupPublicLinkController.h"
#import "TGGroupPublicLinkContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGGroupPublicLinkController ()

@property (nonatomic, strong) id<TGGroupPublicLinkBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGGroupPublicLinkController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGGroupPublicLinkBridge>)bridge {
	__block __weak TGGroupPublicLinkController *controller = nil;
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
	__weak TGGroupPublicLinkController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGGroupPublicLinkController *strongSelf = weakSelf;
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
	TGGroupPublicLinkContent *content = [self.bridge content];
	NSString *chatDetail = [self.bridge chatDetail];
	BOOL hasExistingUsername = [self.bridge hasExistingUsername];
	BOOL hasPublicChats = [self.bridge hasPublicChats];
	BOOL isAvailable = [self.bridge isAvailable];
	NSString *linkName = [self.bridge linkName];
	NSString *prefixText = [self.bridge prefixText];
	NSString *statusText = [self.bridge statusText];
	__weak TGGroupPublicLinkController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_GroupInfo_PublicLink() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = TGStr_Conversation_LinkDialogSave();
	rightBarItem.action = ^{ [weakSelf.bridge save]; [weakSelf refreshScreen]; };
	rightBarItem.enabled = [self canSave];
	rightBarItem.bold = YES;
	screen.rightBarItems = @[ rightBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:TGStr_Channel_Edit_LinkItem() footer:statusText];
	section1.footerPositive = isAvailable;
	[section1 addRow:[[[[[[[TGTableRow textRowWithIdentifier:@"section1_row1" title:nil text:linkName placeholder:TGStr_Group_PublicLink_Placeholder() numeric:NO secure:NO changed:^(NSString *text) { [weakSelf.bridge setLinkName:text]; }] withoutCorrection] fillingRow] focusingOnShow] sanitizedWith:TGTableTextSanitizerUsername] prefixedWith:prefixText] debouncedWithDelay:0.4 action:^{ [weakSelf.bridge runCheck]; [weakSelf refreshScreen]; }]];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:nil footer:nil];
	[section2 addRow:[TGTableRow destructiveRowWithIdentifier:@"section2_row1" title:TGStr_GroupInfo_RemovePublicLink() enabled:YES action:^{ [weakSelf.bridge removePublicLink]; [weakSelf refreshScreen]; }]];
	if (hasExistingUsername) [screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:TGStr_Group_PublicLink_YourPublicLinks() footer:nil];
	for (id<TGGroupPublicLinkItem> item in content.chats) {
	    [section3 addRow:[[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section3_%@", item.identifier] title:item.title detail:chatDetail copyable:NO] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	if (hasPublicChats) [screen addSection:section3];
	return screen;
}

@end
