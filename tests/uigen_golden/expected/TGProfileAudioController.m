#import "TGProfileAudioController.h"
#import "TGProfileAudioContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGProfileAudioController ()

@property (nonatomic, strong) id<TGProfileAudioBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGProfileAudioController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGProfileAudioBridge>)bridge {
	__block __weak TGProfileAudioController *controller = nil;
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
	__weak TGProfileAudioController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGProfileAudioController *strongSelf = weakSelf;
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
	TGProfileAudioContent *content = [self.bridge content];
	NSString *songsFooter = [self.bridge songsFooter];
	__weak TGProfileAudioController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Attachment_ProfileMusic() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 52)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = TGStr_Common_Add();
	rightBarItem.action = ^{ [weakSelf.bridge addTapped]; [weakSelf refreshScreen]; };
	rightBarItem.bold = NO;
	screen.rightBarItems = @[ rightBarItem ];
	screen.editable = YES;
	screen.editableLeft = YES;
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:songsFooter];
	section1.removeAction = ^(NSInteger value) { [weakSelf.bridge removeSongAt:value]; };
	section1.removeTitle = TGStr_Common_Delete();
	section1.reorderAction = ^(NSInteger from, NSInteger to) { [weakSelf.bridge moveSongFrom:from to:to]; };
	for (id<TGProfileAudioItem> item in content.songs) {
	    [section1 addRow:[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.identifier] title:item.title subtitle:item.subtitle action:nil]];
	}
	[screen addSection:section1];
	return screen;
}

@end
