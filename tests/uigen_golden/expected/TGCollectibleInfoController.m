#import "TGCollectibleInfoController.h"
#import "TGCollectibleInfoContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGTableFormat.h"

@interface TGCollectibleInfoController ()

@property (nonatomic, strong) id<TGCollectibleInfoBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGCollectibleInfoController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGCollectibleInfoBridge>)bridge {
	__block __weak TGCollectibleInfoController *controller = nil;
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
	__weak TGCollectibleInfoController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGCollectibleInfoController *strongSelf = weakSelf;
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
	TGCollectibleInfoContent *content = [self.bridge content];
	NSString *cryptoText = [self.bridge cryptoText];
	NSString *fiatText = [self.bridge fiatText];
	BOOL hasFragmentUrl = [self.bridge hasFragmentUrl];
	BOOL hasPhoneInfo = [self.bridge hasPhoneInfo];
	BOOL hasUsernameInfo = [self.bridge hasUsernameInfo];
	long long purchaseDate = [self.bridge purchaseDate];
	NSString *screenTitle = [self.bridge screenTitle];
	NSString *storeName = [self.bridge storeName];
	__weak TGCollectibleInfoController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:screenTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:TGStr_CollectibleItemInfo_PhoneText(screenTitle, storeName, TGTableFormatDate((long long)purchaseDate, TGStr_Error_UnreadableData()), cryptoText, fiatText)];
	if (hasFragmentUrl) [section1 addRow:[TGTableRow actionRowWithIdentifier:@"section1_row1" title:TGStr_CollectibleItemInfo_ButtonOpenInfo() enabled:YES action:^{ [weakSelf.bridge learnMore]; [weakSelf refreshScreen]; }]];
	if (hasPhoneInfo) [screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:nil footer:TGStr_CollectibleItemInfo_UsernameText(screenTitle, storeName, TGTableFormatDate((long long)purchaseDate, TGStr_Error_UnreadableData()), cryptoText, fiatText)];
	if (hasFragmentUrl) [section2 addRow:[TGTableRow actionRowWithIdentifier:@"section2_row1" title:TGStr_CollectibleItemInfo_ButtonOpenInfo() enabled:YES action:^{ [weakSelf.bridge learnMore]; [weakSelf refreshScreen]; }]];
	if (hasUsernameInfo) [screen addSection:section2];
	return screen;
}

@end
