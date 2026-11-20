#import "TGFolderEditorController.h"
#import "TGFolderEditorContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGTableColourSwatchData.h"

@interface TGFolderEditorController ()

@property (nonatomic, strong) id<TGFolderEditorBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGFolderEditorController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGFolderEditorBridge>)bridge {
	__block __weak TGFolderEditorController *controller = nil;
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
	__weak TGFolderEditorController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGFolderEditorController *strongSelf = weakSelf;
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
	TGFolderEditorContent *content = [self.bridge content];
	BOOL draftLoaded = [self.bridge draftLoaded];
	NSString *screenTitle = [self.bridge screenTitle];
	BOOL showsFolderSections = [self.bridge showsFolderSections];
	__weak TGFolderEditorController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:screenTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = TGStr_Common_Done();
	rightBarItem.action = ^{ [weakSelf.bridge saveDraft]; [weakSelf refreshScreen]; };
	rightBarItem.enabled = [self canSave];
	rightBarItem.bold = YES;
	screen.rightBarItems = @[ rightBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	for (id<TGFolderEditorItem> item in content.detailRows) {
	    if (item.isName) [section1 addRow:[TGTableRow textRowWithIdentifier:[NSString stringWithFormat:@"section1_%@", item.identifier] title:nil text:item.title placeholder:TGStr_ChatListFolder_NamePlaceholder() numeric:NO secure:NO changed:^(NSString *text) { [weakSelf.bridge nameChanged:text]; }]];
	    if (item.isIcon) [section1 addRow:[TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"section1_%@", item.identifier] title:item.title detail:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.isColour) [section1 addRow:[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"section1_%@", item.identifier] height:44 data:[TGTableColourSwatchData dataWithSelectedColourId:item.colourId colours:item.colours changed:^(NSInteger value) { [weakSelf.bridge changeItem:item value:value]; }]]];
	}
	if (draftLoaded) [screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:nil footer:TGStr_ChatListFolder_IncludeSectionInfo()];
	for (id<TGFolderEditorItem> item in content.includeRows) {
	    if (item.isSwitch) [section2 addRow:[TGTableRow switchRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.identifier] title:item.title on:item.value changed:^(BOOL on) { [weakSelf.bridge toggleItem:item on:on]; }]];
	    if (item.removable) [section2 addRow:[[TGTableRow chatAvatarRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.identifier] title:item.title subtitle:nil chatId:item.chatId action:nil] removableWhen:YES title:TGStr_ChatList_RemoveFolderAction() action:^{ [weakSelf.bridge removeItem:item]; }]];
	    if (item.enabled) [section2 addRow:[TGTableRow actionRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.identifier] title:item.title enabled:YES action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	if (draftLoaded) [screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:nil footer:TGStr_ChatListFolder_ExcludeSectionInfo()];
	for (id<TGFolderEditorItem> item in content.excludeRows) {
	    if (item.isSwitch) [section3 addRow:[TGTableRow switchRowWithIdentifier:[NSString stringWithFormat:@"section3_%@", item.identifier] title:item.title on:item.value changed:^(BOOL on) { [weakSelf.bridge toggleItem:item on:on]; }]];
	    if (item.removable) [section3 addRow:[[TGTableRow chatAvatarRowWithIdentifier:[NSString stringWithFormat:@"section3_%@", item.identifier] title:item.title subtitle:nil chatId:item.chatId action:nil] removableWhen:YES title:TGStr_ChatList_RemoveFolderAction() action:^{ [weakSelf.bridge removeItem:item]; }]];
	    if (item.enabled) [section3 addRow:[TGTableRow actionRowWithIdentifier:[NSString stringWithFormat:@"section3_%@", item.identifier] title:item.title enabled:YES action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	if (draftLoaded) [screen addSection:section3];
	TGTableSection *section4 = [TGTableSection sectionWithIdentifier:@"section4" header:nil footer:TGStr_ChatListFolder_InviteLinksSectionInfo()];
	for (id<TGFolderEditorItem> item in content.inviteRows) {
	    if (item.removable) [section4 addRow:[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section4_%@", item.identifier] title:item.title subtitle:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] removableWhen:YES title:TGStr_Common_Delete() action:^{ [weakSelf.bridge removeItem:item]; }]];
	    if (item.enabled) [section4 addRow:[TGTableRow actionRowWithIdentifier:[NSString stringWithFormat:@"section4_%@", item.identifier] title:item.title enabled:item.enabled action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	if (showsFolderSections) [screen addSection:section4];
	TGTableSection *section5 = [TGTableSection sectionWithIdentifier:@"section5" header:nil footer:nil];
	for (id<TGFolderEditorItem> item in content.deleteRows) {
	    [section5 addRow:[TGTableRow destructiveRowWithIdentifier:[NSString stringWithFormat:@"section5_%@", item.identifier] title:item.title enabled:YES action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	if (showsFolderSections) [screen addSection:section5];
	return screen;
}

@end
