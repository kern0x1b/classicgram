#import "TGTopicComposeController.h"
#import "TGTopicComposeContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGTopicColourSwatchData.h"

@interface TGTopicComposeController ()

@property (nonatomic, strong) id<TGTopicComposeBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGTopicComposeController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGTopicComposeBridge>)bridge {
	__block __weak TGTopicComposeController *controller = nil;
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
	__weak TGTopicComposeController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGTopicComposeController *strongSelf = weakSelf;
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
	TGTopicComposeContent *content = [self.bridge content];
	BOOL canCreate = [self.bridge canCreate];
	NSString *nameValue = [self.bridge nameValue];
	__weak TGTopicComposeController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_CreateTopic_CreateTitle() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = TGStr_Common_Create();
	rightBarItem.action = ^{ [weakSelf.bridge create]; [weakSelf refreshScreen]; };
	rightBarItem.enabled = canCreate;
	rightBarItem.bold = YES;
	screen.rightBarItems = @[ rightBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	[section1 addRow:[[TGTableRow textRowWithIdentifier:@"section1_row1" title:nil text:nameValue placeholder:TGStr_CreateTopic_EnterTopicTitle() numeric:NO secure:NO changed:^(NSString *text) { [weakSelf.bridge nameChanged:text]; }] focusingOnShow]];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:nil footer:nil];
	for (id<TGTopicComposeItem> item in content.swatchRows) {
	    [section2 addRow:[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"section2_%lld", (long long)item.selectedIndex] height:64 data:[TGTopicColourSwatchData dataWithSelectedIndex:item.selectedIndex colours:item.colours changed:^(NSInteger value) { [weakSelf.bridge changeItem:item value:value]; }]]];
	}
	[screen addSection:section2];
	return screen;
}

@end
