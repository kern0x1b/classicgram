#import "TGFileDetailsController.h"
#import "TGFileDetailsContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGFileDetailsController ()

@property (nonatomic, strong) id<TGFileDetailsBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGFileDetailsController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGFileDetailsBridge>)bridge {
	__block __weak TGFileDetailsController *controller = nil;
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
	__weak TGFileDetailsController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGFileDetailsController *strongSelf = weakSelf;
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
	TGFileDetailsContent *content = [self.bridge content];
	BOOL busy = [self.bridge isBusy];
	NSString *fileTitle = [self.bridge fileTitle];
	__weak TGFileDetailsController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:fileTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.busy = busy;
	screen.rightBarItems = @[ rightBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:TGStr_Attachment_File() footer:nil];
	for (id<TGFileDetailsItem> item in content.infoRows) {
	    [section1 addRow:[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section1_%@", item.identifier] title:item.title detail:item.detail copyable:NO]];
	}
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:nil footer:nil];
	for (id<TGFileDetailsItem> item in content.actionRows) {
	    if (item.isLink) [section2 addRow:[TGTableRow linkRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.identifier] title:item.title tone:TGTableRowToneNormal action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.isDisclosure) [section2 addRow:[TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.identifier] title:item.title detail:nil action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	[screen addSection:section2];
	return screen;
}

@end
