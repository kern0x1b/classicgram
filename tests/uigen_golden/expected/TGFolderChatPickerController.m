#import "TGFolderChatPickerController.h"
#import "TGFolderChatPickerContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGFolderChatPickerController ()

@property (nonatomic, strong) id<TGFolderChatPickerBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGFolderChatPickerController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGFolderChatPickerBridge>)bridge {
	__block __weak TGFolderChatPickerController *controller = nil;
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
	__weak TGFolderChatPickerController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGFolderChatPickerController *strongSelf = weakSelf;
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
	TGFolderChatPickerContent *content = [self.bridge content];
	BOOL hasMoreChats = [self.bridge hasMoreChats];
	BOOL isLoadingChats = [self.bridge isLoadingChats];
	NSString *pickerTitle = [self.bridge pickerTitle];
	__weak TGFolderChatPickerController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:pickerTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = TGStr_Common_Done();
	rightBarItem.action = ^{ [weakSelf.bridge finishPicking]; [weakSelf refreshScreen]; };
	rightBarItem.bold = YES;
	screen.rightBarItems = @[ rightBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	section1.loading = isLoadingChats;
	section1.loadFailed = self.loadFailed;
	section1.loadingFooter = TGStr_Channel_NotificationLoading();
	section1.emptyFooter = TGStr_FoldersPicker_NoChatsToChooseFrom();
	section1.hasMore = hasMoreChats;
	section1.loadMoreAction = ^{ [weakSelf.bridge loadMoreChats]; };
	for (id<TGFolderChatPickerItem> item in content.chats) {
	    [section1 addRow:[[TGTableRow chatAvatarRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.chatId] title:item.title subtitle:item.subtitle chatId:item.chatId action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] checkedWhen:item.selected]];
	}
	[screen addSection:section1];
	return screen;
}

@end
