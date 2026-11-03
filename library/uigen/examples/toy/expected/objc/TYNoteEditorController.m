#import "TYNoteEditorController.h"
#import "TYNoteEditorContent.h"
#import "TYStrings.h"
#import "TYTableEnvironment.h"
#import "TYTableKit.h"
#import "TYTableRow.h"
#import "TYTableScreen.h"
#import "TYTableSection.h"
#import "TYTableBarItem.h"

@interface TYNoteEditorController ()

@property (nonatomic, strong) id<TYNoteEditorBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TYTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;
- (void)save;

@end

@implementation TYNoteEditorController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TYNoteEditorBridge>)bridge {
	__block __weak TYNoteEditorController *controller = nil;
	self = [super initWithBuilder:^{ return [controller buildScreen]; } style:TYTableStyleGrouped];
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
	__weak TYNoteEditorController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TYNoteEditorController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			strongSelf.loadFailed = YES;
			[strongSelf refreshScreen];
			[[TYTableKit environment] presentToastText:TYStr_Toast_CouldNotLoadNote() inView:strongSelf.navigationController.view];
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
	TYNoteEditorContent *content = [self.bridge content];
	NSString *trimmedTitleText = [content.titleText stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if (!trimmedTitleText.length && content.pinned) {
		[[TYTableKit environment] presentAlertText:TYStr_NoteEditor_ErrorTitleEmpty()];
		return;
	}
	self.saving = YES;
	[self refreshScreen];
	__weak TYNoteEditorController *weakSelf = self;
	[self.bridge saveNote:trimmedTitleText pinned:content.pinned completion:^(NSError *error) {
		__strong TYNoteEditorController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.saving = NO;
		[strongSelf.screen finishRequestWithSuccess:error == nil successPolicy:(TYTableRequestPolicyPop | TYTableRequestPolicyToast) failurePolicy:(TYTableRequestPolicyReload | TYTableRequestPolicyToast) errorText:(error == nil ? TYStr_Toast_NoteSaved() : TYStr_Toast_CouldNotSaveNote())];
	}];
}

- (TYTableScreen *)buildScreen {
	TYNoteEditorContent *content = [self.bridge content];
	BOOL deleteShown = [self.bridge deleteRowShownWithTitleText:content.titleText];
	__weak TYNoteEditorController *weakSelf = self;
	TYTableScreen *screen = [TYTableScreen screenWithTitle:TYStr_NoteEditor_Title() copiedText:nil fidelity:TYTableFidelityMake(TYTableSeparatorSystem, TYTableAlignmentSystem, TYTableLinkHighlightSystem, TYTableAppearReload, 8, 1, 44)];
	TYTableBarItem *rightBarItem = [TYTableBarItem barItem];
	rightBarItem.title = TYStr_Common_Save();
	rightBarItem.action = ^{ [weakSelf save]; };
	rightBarItem.enabled = [self canSave];
	rightBarItem.bold = YES;
	screen.rightBarItems = @[ rightBarItem ];
	TYTableSection *section1 = [TYTableSection sectionWithIdentifier:@"section1" header:nil footer:TYStr_NoteEditor_Footer()];
	[section1 addRow:[[[TYTableRow textRowWithIdentifier:@"section1_row1" title:nil text:content.titleText placeholder:TYStr_NoteEditor_TitlePlaceholder() numeric:NO secure:NO changed:^(NSString *text) { [weakSelf.bridge setTitleText:text]; }] limitedToLength:96] fillingRow]];
	[screen addSection:section1];
	TYTableSection *section2 = [TYTableSection sectionWithIdentifier:@"section2" header:nil footer:nil];
	[section2 addRow:[TYTableRow switchRowWithIdentifier:@"section2_row1" title:TYStr_NoteEditor_Pinned() on:content.pinned changed:^(BOOL on) { [weakSelf.bridge setPinned:on]; [weakSelf refreshScreen]; }]];
	[screen addSection:section2];
	TYTableSection *section3 = [TYTableSection sectionWithIdentifier:@"section3" header:nil footer:nil];
	[section3 addRow:[TYTableRow destructiveRowWithIdentifier:@"section3_row1" title:TYStr_NoteEditor_Delete() enabled:YES action:^{ [weakSelf.bridge clearNote]; [weakSelf refreshScreen]; }]];
	if (deleteShown) [screen addSection:section3];
	return screen;
}

@end
