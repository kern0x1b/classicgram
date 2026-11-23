#import "TGSimilarChannelsController.h"
#import "TGSimilarChannelsContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGSimilarChannelsController ()

@property (nonatomic, strong) id<TGSimilarChannelsBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;
- (void)pickItem:(id<TGSimilarChannelsItem>)item;

@end

@implementation TGSimilarChannelsController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGSimilarChannelsBridge>)bridge {
	__block __weak TGSimilarChannelsController *controller = nil;
	self = [super initWithBuilder:^{ return [controller buildScreen]; } style:TGTableStylePlain];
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
	__weak TGSimilarChannelsController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGSimilarChannelsController *strongSelf = weakSelf;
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
	TGSimilarChannelsContent *content = [self.bridge content];
	NSString *titleText = [self.bridge titleText];
	__weak TGSimilarChannelsController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:titleText copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	for (id<TGSimilarChannelsItem> item in content.chats) {
	    [section1 addRow:[TGTableRow chatAvatarRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.chatId] title:item.title subtitle:nil chatId:item.chatId action:^{ [weakSelf pickItem:item]; }]];
	}
	[screen addSection:section1];
	return screen;
}

- (void)pickItem:(id<TGSimilarChannelsItem>)item {
	void (^pick)(id<TGSimilarChannelsItem>) = self.onPick;
	[self.navigationController popViewControllerAnimated:YES];
	if (pick)
		pick(item);
}

@end
