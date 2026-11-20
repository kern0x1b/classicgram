#import "TGCountryPickerController.h"
#import "TGCountryPickerContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGCountryPickerRowData.h"

@interface TGCountryPickerController ()

@property (nonatomic, strong) id<TGCountryPickerBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGCountryPickerController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGCountryPickerBridge>)bridge {
	__block __weak TGCountryPickerController *controller = nil;
	self = [super initWithBuilder:^{ return [controller buildScreen]; } style:TGTableStylePlain];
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
	__weak TGCountryPickerController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGCountryPickerController *strongSelf = weakSelf;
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
	TGCountryPickerContent *content = [self.bridge content];
	NSArray *indexTitles = [self.bridge indexTitles];
	__weak TGCountryPickerController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Login_SelectCountry_Title() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *leftBarItem = [TGTableBarItem barItem];
	leftBarItem.title = TGStr_Common_Cancel();
	leftBarItem.action = ^{ [weakSelf.bridge cancelPressed]; [weakSelf refreshScreen]; };
	screen.leftBarItems = @[ leftBarItem ];
	screen.sectionIndexTitles = indexTitles;
	screen.searchPlaceholder = TGStr_Common_Search();
	screen.searchChanged = ^(NSString *text) { [weakSelf.bridge applyQuery:text]; };
	TGTableSection *listSection = nil;
	NSString *listTitle = nil;
	for (id<TGCountryPickerItem> item in content.countries) {
	    if (listSection == nil || ![item.sectionTitle isEqualToString:listTitle]) {
	        listTitle = item.sectionTitle;
	        listSection = [TGTableSection sectionWithIdentifier:listTitle header:(listTitle.length > 0 ? listTitle : nil) footer:nil];
	        [screen addSection:listSection];
	    }
	    [listSection addRow:[[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"row_%@", item.identifier] height:44 data:[TGCountryPickerRowData dataWithTitle:item.title code:item.code reservesIndex:item.reservesIndex]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	return screen;
}

@end
