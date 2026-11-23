#import "TGStickerSetEditorController.h"
#import "TGStickerSetEditorContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGStickerRowData.h"

@interface TGStickerSetEditorController ()

@property (nonatomic, strong) id<TGStickerSetEditorBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGStickerSetEditorController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGStickerSetEditorBridge>)bridge {
	__block __weak TGStickerSetEditorController *controller = nil;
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
	__weak TGStickerSetEditorController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGStickerSetEditorController *strongSelf = weakSelf;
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
	TGStickerSetEditorContent *content = [self.bridge content];
	BOOL canCreate = [self.bridge canCreate];
	BOOL isCreated = [self.bridge isCreated];
	NSString *screenTitle = [self.bridge screenTitle];
	BOOL showsActions = [self.bridge showsActions];
	BOOL showsCreate = [self.bridge showsCreate];
	NSString *stickersFooterText = [self.bridge stickersFooterText];
	__weak TGStickerSetEditorController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:screenTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem1 = [TGTableBarItem barItem];
	rightBarItem1.title = TGStr_Common_Create();
	rightBarItem1.action = ^{ [weakSelf.bridge createTapped]; [weakSelf refreshScreen]; };
	rightBarItem1.enabled = canCreate;
	rightBarItem1.bold = YES;
	rightBarItem1.hidden = !(showsCreate);
	TGTableBarItem *rightBarItem2 = [TGTableBarItem barItem];
	rightBarItem2.title = TGStr_Common_More();
	rightBarItem2.action = ^{ [weakSelf.bridge actionsTapped]; [weakSelf refreshScreen]; };
	rightBarItem2.bold = YES;
	rightBarItem2.hidden = !(showsActions);
	screen.rightBarItems = @[ rightBarItem1, rightBarItem2 ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	for (id<TGStickerSetEditorItem> item in content.fields) {
	    [section1 addRow:[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section1_%@", item.identifier] title:item.title detail:item.detail copyable:NO]];
	}
	if (isCreated) [screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:nil footer:stickersFooterText];
	section2.reorderAction = ^(NSInteger from, NSInteger to) { [weakSelf.bridge move:from to:to]; };
	for (id<TGStickerSetEditorItem> item in content.stickers) {
	    if (item.isSticker) [section2 addRow:[[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.identifier] height:51 data:[TGStickerRowData dataWithEmoji:item.emoji pending:item.pending path:item.path uniqueId:item.uniqueId thumbFileId:item.thumbFileId]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.isAdd) [section2 addRow:[TGTableRow actionRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.identifier] title:TGStr_StickerPack_AddSticker() enabled:YES action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	[screen addSection:section2];
	return screen;
}

@end
