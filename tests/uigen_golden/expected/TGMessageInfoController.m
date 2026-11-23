#import "TGMessageInfoController.h"
#import "TGMessageInfoContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGMessageInfoRatingData.h"

@interface TGMessageInfoController ()

@property (nonatomic, strong) id<TGMessageInfoBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGMessageInfoController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGMessageInfoBridge>)bridge {
	__block __weak TGMessageInfoController *controller = nil;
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
	__weak TGMessageInfoController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGMessageInfoController *strongSelf = weakSelf;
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
	TGMessageInfoContent *content = [self.bridge content];
	__weak TGMessageInfoController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Chat_MessageInfo() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *listSection = nil;
	NSString *listTitle = nil;
	for (id<TGMessageInfoItem> item in content.rows) {
	    if (listSection == nil || ![item.sectionTitle isEqualToString:listTitle]) {
	        listTitle = item.sectionTitle;
	        listSection = [TGTableSection sectionWithIdentifier:listTitle header:(listTitle.length > 0 ? listTitle : nil) footer:nil];
	        [screen addSection:listSection];
	    }
	    if (item.isRating) [listSection addRow:[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"row_%@", item.identifier] height:44 data:[TGMessageInfoRatingData dataWithTitle:item.title changed:^(NSInteger value) { [weakSelf.bridge changeItem:item value:value]; }]]];
	    if (item.isDestructive) [listSection addRow:[TGTableRow destructiveRowWithIdentifier:[NSString stringWithFormat:@"row_%@", item.identifier] title:item.title enabled:YES action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.isDisclosure) [listSection addRow:[TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"row_%@", item.identifier] title:item.title detail:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.isAction) [listSection addRow:[TGTableRow actionRowWithIdentifier:[NSString stringWithFormat:@"row_%@", item.identifier] title:item.title enabled:YES action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.isValue) [listSection addRow:[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"row_%@", item.identifier] title:item.title detail:item.detail copyable:NO]];
	}
	return screen;
}

@end
