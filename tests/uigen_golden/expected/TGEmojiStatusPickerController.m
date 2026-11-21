#import "TGEmojiStatusPickerController.h"
#import "TGEmojiStatusPickerContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGEmojiStatusPickerController ()

@property (nonatomic, strong) id<TGEmojiStatusPickerBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGEmojiStatusPickerController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGEmojiStatusPickerBridge>)bridge {
	__block __weak TGEmojiStatusPickerController *controller = nil;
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
	__weak TGEmojiStatusPickerController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGEmojiStatusPickerController *strongSelf = weakSelf;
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
	TGEmojiStatusPickerContent *content = [self.bridge content];
	NSString *footerText = [self.bridge footerText];
	BOOL noneSelected = [self.bridge noneSelected];
	__weak TGEmojiStatusPickerController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Premium_EmojiStatus() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"none" header:nil footer:nil];
	[section1 addRow:[[[[TGTableRow valueRowWithIdentifier:@"none_row1" title:TGStr_EmojiStatusPicker_NoStatus() detail:nil copyable:NO] tappedWith:^{ [weakSelf.bridge tapNoStatus]; [weakSelf refreshScreen]; }] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleSystem detailLines:1 disclosed:NO] checkedWhen:noneSelected]];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"icons" header:nil footer:footerText];
	for (id<TGEmojiStatusPickerItem> item in content.icons) {
	    [section2 addRow:[[[TGTableRow imageRowWithIdentifier:[NSString stringWithFormat:@"icons_%lld", (long long)item.identifier] title:item.title subtitle:nil image:item.image action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] styledWithTitleStyle:TGTableTextStyleRegular28 detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:NO] checkedWhen:item.selected]];
	}
	[screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"clear" header:nil footer:nil];
	[section3 addRow:[TGTableRow destructiveRowWithIdentifier:@"clear_row1" title:TGStr_EmojiStatusPicker_ClearRecent() enabled:YES action:^{ [weakSelf.bridge confirmClearRecent]; [weakSelf refreshScreen]; }]];
	[screen addSection:section3];
	return screen;
}

@end
