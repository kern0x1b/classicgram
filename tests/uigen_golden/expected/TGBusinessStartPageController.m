#import "TGBusinessStartPageController.h"
#import "TGBusinessStartPageContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGBusinessStartPageStickerPickerViewController.h"

@interface TGBusinessStartPageController ()

@property (nonatomic, strong) id<TGBusinessStartPageBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;
- (void)save;
- (void)openStickerPicker;

@end

@implementation TGBusinessStartPageController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGBusinessStartPageBridge>)bridge {
	__block __weak TGBusinessStartPageController *controller = nil;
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
	__weak TGBusinessStartPageController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGBusinessStartPageController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			strongSelf.loadFailed = YES;
			[strongSelf refreshScreen];
			[[TGTableKit environment] presentToastText:TGStr_Toast_CouldNotLoadBusinessSettings() inView:strongSelf.navigationController.view];
			return;
		}
		strongSelf.loaded = YES;
		[strongSelf refreshScreen];
	}];
}

- (void)save {
	if (self.saving)
		return;
	[self.tableView endEditing:YES];
	TGBusinessStartPageContent *content = [self.bridge content];
	self.saving = YES;
	[self refreshScreen];
	__weak TGBusinessStartPageController *weakSelf = self;
	[self.bridge saveStartPage:content.titleText messageText:content.messageText sticker:content.sticker completion:^(NSError *error) {
		__strong TGBusinessStartPageController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.saving = NO;
		[strongSelf.screen finishRequestWithSuccess:error == nil successPolicy:(TGTableRequestPolicyPop | TGTableRequestPolicyToast) failurePolicy:(TGTableRequestPolicyReload | TGTableRequestPolicyToast) errorText:(error == nil ? TGStr_Toast_StartPageSaved() : TGStr_Toast_CouldNotSaveStartPage())];
	}];
}

- (TGTableScreen *)buildScreen {
	TGBusinessStartPageContent *content = [self.bridge content];
	BOOL hasSticker = [self.bridge hasSticker:content.sticker];
	NSString *stickerText = [self.bridge stickerText:content.sticker];
	__weak TGBusinessStartPageController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Business_Intro_Title() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = TGStr_Common_Save();
	rightBarItem.action = ^{ [weakSelf save]; };
	rightBarItem.enabled = [self canSave];
	rightBarItem.bold = YES;
	screen.rightBarItems = @[ rightBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:TGStr_Business_Intro_IntroTitlePlaceholder() footer:nil];
	[section1 addRow:[[[[TGTableRow textRowWithIdentifier:@"section1_row1" title:nil text:content.titleText placeholder:TGStr_Business_Intro_IntroTitlePlaceholder() numeric:NO secure:NO changed:^(NSString *text) { [weakSelf.bridge setTitleText:text]; }] limitedToLength:32] fillingRow] returningToNext]];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:TGStr_Conversation_InputTextPlaceholder() footer:TGStr_Business_IntroInfo()];
	[section2 addRow:[[[TGTableRow textRowWithIdentifier:@"section2_row1" title:nil text:content.messageText placeholder:TGStr_Business_Intro_IntroTextPlaceholder() numeric:NO secure:NO changed:^(NSString *text) { [weakSelf.bridge setMessageText:text]; }] limitedToLength:70] fillingRow]];
	[screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:nil footer:nil];
	[section3 addRow:[TGTableRow disclosureRowWithIdentifier:@"section3_row1" title:TGStr_Message_Sticker() detail:stickerText action:^{ [weakSelf openStickerPicker]; }]];
	[screen addSection:section3];
	TGTableSection *section4 = [TGTableSection sectionWithIdentifier:@"section4" header:nil footer:nil];
	[section4 addRow:[TGTableRow destructiveRowWithIdentifier:@"section4_row1" title:TGStr_Business_Intro_RemoveSticker() enabled:YES action:^{ [weakSelf.bridge removeSticker]; [weakSelf refreshScreen]; }]];
	if (hasSticker) [screen addSection:section4];
	return screen;
}

- (void)openStickerPicker {
	__weak TGBusinessStartPageController *weakSelf = self;
	TGBusinessStartPageStickerPickerViewController *stickerPicker = [[TGBusinessStartPageStickerPickerViewController alloc] init];
	stickerPicker.onPicked = ^(id sticker) {
		[weakSelf.bridge pickedSticker:sticker];
		[weakSelf refreshScreen];
	};
	[self.navigationController pushViewController:stickerPicker animated:YES];
}

@end
