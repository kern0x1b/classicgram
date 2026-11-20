#import "TGChatIdPickerController.h"
#import "TGChatIdPickerContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGChatIdPickerController ()

@property (nonatomic, strong) id<TGChatIdPickerBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGChatIdPickerController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGChatIdPickerBridge>)bridge {
	__block __weak TGChatIdPickerController *controller = nil;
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
	__weak TGChatIdPickerController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGChatIdPickerController *strongSelf = weakSelf;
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
	TGChatIdPickerContent *content = [self.bridge content];
	BOOL canConfirm = [self.bridge canConfirm];
	NSString *confirmButtonTitle = [self.bridge confirmButtonTitle];
	NSString *pickerTitle = [self.bridge pickerTitle];
	NSString *promptText = [self.bridge promptText];
	BOOL showsConfirm = [self.bridge showsConfirm];
	__weak TGChatIdPickerController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:pickerTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = confirmButtonTitle;
	rightBarItem.action = ^{ [weakSelf.bridge confirm]; [weakSelf refreshScreen]; };
	rightBarItem.enabled = canConfirm;
	rightBarItem.bold = YES;
	rightBarItem.hidden = !(showsConfirm);
	screen.rightBarItems = @[ rightBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:promptText footer:nil];
	for (id<TGChatIdPickerItem> item in content.chats) {
	    [section1 addRow:[[TGTableRow chatAvatarRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.chatId] title:item.title subtitle:nil chatId:item.chatId action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] checkedWhen:item.selected]];
	}
	[screen addSection:section1];
	return screen;
}

@end
