#import "TGGiftPremiumController.h"
#import "TGGiftPremiumContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGGiftPremiumController ()

@property (nonatomic, strong) id<TGGiftPremiumBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGGiftPremiumController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGGiftPremiumBridge>)bridge {
	__block __weak TGGiftPremiumController *controller = nil;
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
	__weak TGGiftPremiumController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGGiftPremiumController *strongSelf = weakSelf;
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
	TGGiftPremiumContent *content = [self.bridge content];
	BOOL canSend = [self.bridge canSend];
	BOOL hasOptions = [self.bridge hasOptions];
	BOOL isLoading = [self.bridge isLoading];
	NSString *messageText = [self.bridge messageText];
	NSString *tierHeader = [self.bridge tierHeader];
	__weak TGGiftPremiumController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Premium_Gift_ContactSelection_Title() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = TGStr_MediaPicker_Send();
	rightBarItem.action = ^{ [weakSelf.bridge send]; [weakSelf refreshScreen]; };
	rightBarItem.enabled = canSend;
	rightBarItem.bold = YES;
	screen.rightBarItems = @[ rightBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:tierHeader footer:nil];
	section1.loading = isLoading;
	section1.loadFailed = self.loadFailed;
	section1.loadingFooter = TGStr_Channel_NotificationLoading();
	section1.emptyFooter = TGStr_Premium_GiftOptionsUnavailable();
	for (id<TGGiftPremiumItem> item in content.tiers) {
	    [section1 addRow:[[[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.rowId] title:item.title detail:item.detail copyable:NO] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] checkedWhen:item.selected]];
	}
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:TGStr_Gift_Send_Customize_MessagePlaceholder() footer:nil];
	[section2 addRow:[[TGTableRow textRowWithIdentifier:@"section2_row1" title:nil text:messageText placeholder:TGStr_Gift_Send_Customize_MessageFieldPlaceholder() numeric:NO secure:NO changed:^(NSString *text) { [weakSelf.bridge setMessageText:text]; }] fillingRow]];
	if (hasOptions) [screen addSection:section2];
	return screen;
}

@end
