#import "TGStarsDetailController.h"
#import "TGStarsDetailContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGStarsDetailController ()

@property (nonatomic, strong) id<TGStarsDetailBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGStarsDetailController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGStarsDetailBridge>)bridge {
	__block __weak TGStarsDetailController *controller = nil;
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
	__weak TGStarsDetailController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGStarsDetailController *strongSelf = weakSelf;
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
	TGStarsDetailContent *content = [self.bridge content];
	NSString *actionsCommentText = [self.bridge actionsCommentText];
	BOOL actionsEnabled = [self.bridge actionsEnabled];
	NSString *commentText = [self.bridge commentText];
	BOOL hasActions = [self.bridge hasActions];
	NSString *screenTitle = [self.bridge screenTitle];
	__weak TGStarsDetailController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:screenTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorGrouped, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:commentText];
	for (id<TGStarsDetailItem> item in content.details) {
	    [section1 addRow:[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section1_%@", item.identifier] title:item.title detail:item.detail copyable:NO]];
	}
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:nil footer:actionsCommentText];
	for (id<TGStarsDetailItem> item in content.actions) {
	    if (item.muted) [section2 addRow:[[[TGTableRow linkRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.identifier] title:item.title tone:TGTableRowToneMuted action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] withDetail:item.detail] enabledWhen:actionsEnabled]];
	    if (item.destructive) [section2 addRow:[[[TGTableRow linkRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.identifier] title:item.title tone:TGTableRowToneDestructive action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] withDetail:item.detail] enabledWhen:actionsEnabled]];
	    if (item.accent) [section2 addRow:[[[TGTableRow linkRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.identifier] title:item.title tone:TGTableRowToneAccent action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] withDetail:item.detail] enabledWhen:actionsEnabled]];
	}
	if (hasActions) [screen addSection:section2];
	return screen;
}

@end
