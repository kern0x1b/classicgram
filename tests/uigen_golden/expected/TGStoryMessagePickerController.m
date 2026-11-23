#import "TGStoryMessagePickerController.h"
#import "TGStoryMessagePickerContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGStoryMessagePickerController ()

@property (nonatomic, strong) id<TGStoryMessagePickerBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGStoryMessagePickerController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGStoryMessagePickerBridge>)bridge {
	__block __weak TGStoryMessagePickerController *controller = nil;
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
	__weak TGStoryMessagePickerController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGStoryMessagePickerController *strongSelf = weakSelf;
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
	TGStoryMessagePickerContent *content = [self.bridge content];
	NSString *chatTitle = [self.bridge chatTitle];
	__weak TGStoryMessagePickerController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:chatTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorGrouped, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 56)];
	TGTableBarItem *leftBarItem = [TGTableBarItem barItem];
	leftBarItem.title = TGStr_Common_Cancel();
	leftBarItem.action = ^{ [weakSelf.bridge cancelPicker]; [weakSelf refreshScreen]; };
	screen.leftBarItems = @[ leftBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	section1.loading = !self.loaded && !self.loadFailed;
	section1.loadFailed = self.loadFailed;
	section1.loadingFooter = TGStr_Story_Areas_LoadingMessages();
	section1.emptyFooter = TGStr_Story_Areas_NoMessage();
	for (id<TGStoryMessagePickerItem> item in content.messages) {
	    [section1 addRow:[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.rowId] title:item.title subtitle:item.subtitle action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] wrappingTitleToLines:2]];
	}
	[screen addSection:section1];
	return screen;
}

@end
