#import "TGPollComposerController.h"
#import "TGPollComposerContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGPollComposerController ()

@property (nonatomic, strong) id<TGPollComposerBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGPollComposerController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGPollComposerBridge>)bridge {
	__block __weak TGPollComposerController *controller = nil;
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
	__weak TGPollComposerController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGPollComposerController *strongSelf = weakSelf;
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
	TGPollComposerContent *content = [self.bridge content];
	BOOL allowsMultiple = [self.bridge allowsMultiple];
	BOOL anonymous = [self.bridge anonymous];
	BOOL canSend = [self.bridge canSend];
	NSString *explanationText = [self.bridge explanationText];
	BOOL multipleAnswers = [self.bridge multipleAnswers];
	NSString *optionsFooter = [self.bridge optionsFooter];
	NSString *questionText = [self.bridge questionText];
	BOOL quizMode = [self.bridge quizMode];
	NSString *settingsFooter = [self.bridge settingsFooter];
	__weak TGPollComposerController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_CreatePoll_Title() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *leftBarItem = [TGTableBarItem barItem];
	leftBarItem.title = TGStr_Common_Cancel();
	leftBarItem.action = ^{ [weakSelf.bridge cancelPressed]; [weakSelf refreshScreen]; };
	screen.leftBarItems = @[ leftBarItem ];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = TGStr_MediaPicker_Send();
	rightBarItem.action = ^{ [weakSelf.bridge sendPressed]; [weakSelf refreshScreen]; };
	rightBarItem.enabled = canSend;
	rightBarItem.bold = YES;
	screen.rightBarItems = @[ rightBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"question" header:TGStr_CreatePoll_TextHeader() footer:nil];
	[section1 addRow:[[[[[TGTableRow textRowWithIdentifier:@"question_text" title:nil text:questionText placeholder:TGStr_CreatePoll_TextPlaceholder() numeric:NO secure:NO changed:^(NSString *text) { [weakSelf.bridge setQuestionText:text]; }] limitedToLength:255] fillingRow] focusingOnShow] returningToNext]];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"options" header:TGStr_CreatePoll_OptionsTitle() footer:optionsFooter];
	for (id<TGPollComposerItem> item in content.options) {
	    if (item.showsCheck) [section2 addRow:[[[[[[TGTableRow textRowWithIdentifier:[NSString stringWithFormat:@"options_%lld", (long long)item.position] title:nil text:item.text placeholder:item.placeholder numeric:NO secure:NO changed:^(NSString *text) { [weakSelf.bridge changeItem:item text:text]; }] limitedToLength:100] fillingRow] returningToNext] markedWhen:item.checked tappedWith:^{ [weakSelf.bridge markItem:item]; }] removableWhen:item.canRemove title:TGStr_Common_Delete() action:^{ [weakSelf.bridge removeItem:item]; }]];
	    if (item.plain) [section2 addRow:[[[[[TGTableRow textRowWithIdentifier:[NSString stringWithFormat:@"options_%lld", (long long)item.position] title:nil text:item.text placeholder:item.placeholder numeric:NO secure:NO changed:^(NSString *text) { [weakSelf.bridge changeItem:item text:text]; }] limitedToLength:100] fillingRow] returningToNext] removableWhen:item.canRemove title:TGStr_Common_Delete() action:^{ [weakSelf.bridge removeItem:item]; }]];
	}
	[screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"settings" header:TGStr_CreatePoll_SettingsTitle() footer:settingsFooter];
	[section3 addRow:[TGTableRow switchRowWithIdentifier:@"anonymous" title:TGStr_CreatePoll_Anonymous() on:anonymous changed:^(BOOL on) { [weakSelf.bridge setAnonymous:on]; }]];
	if (allowsMultiple) [section3 addRow:[TGTableRow switchRowWithIdentifier:@"multiple" title:TGStr_CreatePoll_MultiAnswer() on:multipleAnswers changed:^(BOOL on) { [weakSelf.bridge setMultipleAnswers:on]; }]];
	[section3 addRow:[TGTableRow switchRowWithIdentifier:@"quiz" title:TGStr_CreatePoll_Quiz() on:quizMode changed:^(BOOL on) { [weakSelf.bridge setQuizMode:on]; }]];
	[screen addSection:section3];
	TGTableSection *section4 = [TGTableSection sectionWithIdentifier:@"explanation" header:TGStr_CreatePoll_ExplanationHeader() footer:TGStr_CreatePoll_ExplanationInfo()];
	[section4 addRow:[[[TGTableRow textRowWithIdentifier:@"explanation_text" title:nil text:explanationText placeholder:TGStr_CreatePoll_Explanation() numeric:NO secure:NO changed:^(NSString *text) { [weakSelf.bridge setExplanationText:text]; }] limitedToLength:200] fillingRow]];
	if (quizMode) [screen addSection:section4];
	return screen;
}

@end
