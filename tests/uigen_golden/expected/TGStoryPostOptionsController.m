#import "TGStoryPostOptionsController.h"
#import "TGStoryPostOptionsContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGTableStoryPreviewData.h"

@interface TGStoryPostOptionsController ()

@property (nonatomic, strong) id<TGStoryPostOptionsBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGStoryPostOptionsController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGStoryPostOptionsBridge>)bridge {
	__block __weak TGStoryPostOptionsController *controller = nil;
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
	__weak TGStoryPostOptionsController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGStoryPostOptionsController *strongSelf = weakSelf;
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
	TGStoryPostOptionsContent *content = [self.bridge content];
	__weak TGStoryPostOptionsController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Notification_LockScreenStoryPlaceholder() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *leftBarItem = [TGTableBarItem barItem];
	leftBarItem.title = TGStr_Common_Cancel();
	leftBarItem.action = ^{ [weakSelf.bridge cancelPressed]; [weakSelf refreshScreen]; };
	screen.leftBarItems = @[ leftBarItem ];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = TGStr_Stars_Transaction_Reaction_Post();
	rightBarItem.action = ^{ [weakSelf.bridge postPressed]; [weakSelf refreshScreen]; };
	rightBarItem.bold = NO;
	screen.rightBarItems = @[ rightBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	section1.headerSlotData = [TGTableStoryPreviewData dataWithPreview:content.previewImage];
	section1.headerSlotHeight = 148;
	[section1 addRow:[TGTableRow textRowWithIdentifier:@"section1_row1" title:nil text:content.caption placeholder:TGStr_MediaPicker_AddCaption() numeric:NO secure:NO changed:^(NSString *text) { [weakSelf.bridge changeCaption:text]; }]];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:nil footer:nil];
	[section2 addRow:[TGTableRow disclosureRowWithIdentifier:@"section2_row1" title:TGStr_Story_Privacy_PostStoryAs() detail:content.chatTitle action:^{ [weakSelf.bridge changeChat]; [weakSelf refreshScreen]; }]];
	if (content.showsChat) [screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:nil footer:nil];
	[section3 addRow:[TGTableRow disclosureRowWithIdentifier:@"section3_row1" title:TGStr_Story_Context_Privacy() detail:content.privacyDetail action:^{ [weakSelf.bridge changePrivacy]; [weakSelf refreshScreen]; }]];
	if (content.showsPrivacyExceptions) [section3 addRow:[TGTableRow disclosureRowWithIdentifier:@"section3_row2" title:TGStr_Story_Privacy_HideFrom() detail:content.privacyExceptDetail action:^{ [weakSelf.bridge changePrivacyExceptions]; [weakSelf refreshScreen]; }]];
	if (content.showsPrivacy) [screen addSection:section3];
	TGTableSection *section4 = [TGTableSection sectionWithIdentifier:@"section4" header:nil footer:content.periodFooter];
	[section4 addRow:[TGTableRow disclosureRowWithIdentifier:@"section4_row1" title:TGStr_Stories_ExpiresIn() detail:content.periodDetail action:^{ [weakSelf.bridge changePeriod]; [weakSelf refreshScreen]; }]];
	[screen addSection:section4];
	TGTableSection *section5 = [TGTableSection sectionWithIdentifier:@"section5" header:nil footer:content.areasFooter];
	[section5 addRow:[TGTableRow disclosureRowWithIdentifier:@"section5_row1" title:TGStr_Story_Areas_Title() detail:content.areasDetail action:^{ [weakSelf.bridge editAreas]; [weakSelf refreshScreen]; }]];
	[screen addSection:section5];
	TGTableSection *section6 = [TGTableSection sectionWithIdentifier:@"section6" header:nil footer:content.pageFooter];
	[section6 addRow:[TGTableRow switchRowWithIdentifier:@"section6_row1" title:TGStr_Story_Privacy_KeepOnMyPage() on:content.toProfile changed:^(BOOL on) { [weakSelf.bridge changeToProfile:on]; }]];
	[screen addSection:section6];
	return screen;
}

@end
