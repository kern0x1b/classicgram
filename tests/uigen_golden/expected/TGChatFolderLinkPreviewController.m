#import "TGChatFolderLinkPreviewController.h"
#import "TGChatFolderLinkPreviewContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGChatFolderLinkPreviewController ()

@property (nonatomic, strong) id<TGChatFolderLinkPreviewBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGChatFolderLinkPreviewController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGChatFolderLinkPreviewBridge>)bridge {
	__block __weak TGChatFolderLinkPreviewController *controller = nil;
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
	__weak TGChatFolderLinkPreviewController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGChatFolderLinkPreviewController *strongSelf = weakSelf;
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
	TGChatFolderLinkPreviewContent *content = [self.bridge content];
	NSString *addedText = [self.bridge addedText];
	BOOL canJoin = [self.bridge canJoin];
	NSString *joinTitle = [self.bridge joinTitle];
	NSString *missingTitle = [self.bridge missingTitle];
	BOOL needsJoinAction = [self.bridge needsJoinAction];
	NSString *screenTitle = [self.bridge screenTitle];
	__weak TGChatFolderLinkPreviewController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:screenTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	screen.bottomButtonTitle = joinTitle;
	screen.bottomButtonAction = ^{ [weakSelf.bridge joinPressed]; [weakSelf refreshScreen]; };
	screen.bottomButtonEnabled = canJoin;
	screen.bottomButtonHidden = !needsJoinAction;
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:missingTitle footer:addedText];
	for (id<TGChatFolderLinkPreviewItem> item in content.chats) {
	    [section1 addRow:[[TGTableRow chatAvatarRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.chatId] title:item.title subtitle:nil chatId:item.chatId action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] checkedWhen:item.selected]];
	}
	[screen addSection:section1];
	return screen;
}

@end
