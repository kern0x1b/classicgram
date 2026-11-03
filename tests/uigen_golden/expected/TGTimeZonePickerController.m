#import "TGTimeZonePickerController.h"
#import "TGTimeZonePickerContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGTimeZonePickerController ()

@property (nonatomic, strong) id<TGTimeZonePickerBridge> bridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;
- (void)pickItem:(id<TGTimeZonePickerItem>)item;

@end

@implementation TGTimeZonePickerController

- (instancetype)initWithBridge:(id<TGTimeZonePickerBridge>)bridge {
	__block __weak TGTimeZonePickerController *controller = nil;
	self = [super initWithBuilder:^{ return [controller buildScreen]; } style:TGTableStylePlain];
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
	__weak TGTimeZonePickerController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGTimeZonePickerController *strongSelf = weakSelf;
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
	TGTimeZonePickerContent *content = [self.bridge content];
	__weak TGTimeZonePickerController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_TimeZoneSelection_Title() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	screen.revealsChecked = YES;
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	for (id<TGTimeZonePickerItem> item in content.zones) {
	    [section1 addRow:[[[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section1_%@", item.zoneId] title:item.title detail:item.detail copyable:NO] tappedWith:^{ [weakSelf pickItem:item]; }] checkedWhen:item.selected]];
	}
	[screen addSection:section1];
	return screen;
}

- (void)pickItem:(id<TGTimeZonePickerItem>)item {
	void (^pick)(id<TGTimeZonePickerItem>) = self.onPick;
	[self.navigationController popViewControllerAnimated:YES];
	if (pick)
		pick(item);
}

@end
