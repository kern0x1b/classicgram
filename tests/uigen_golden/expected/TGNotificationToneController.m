#import "TGNotificationToneController.h"
#import "TGNotificationToneContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGNotificationToneController ()

@property (nonatomic, strong) id<TGNotificationToneBridge> bridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGNotificationToneController

- (instancetype)initWithBridge:(id<TGNotificationToneBridge>)bridge {
	__block __weak TGNotificationToneController *controller = nil;
	self = [super initWithBuilder:^{ return [controller buildScreen]; } style:TGTableStyleGrouped];
	if (!self)
		return nil;
	controller = self;
	_bridge = bridge;
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self loadContent];
}

- (BOOL)canSave {
	return !self.saving && self.loaded && !self.loadFailed;
}

- (void)loadContent {
	__weak TGNotificationToneController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGNotificationToneController *strongSelf = weakSelf;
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
	TGNotificationToneContent *content = [self.bridge content];
	__weak TGNotificationToneController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Notifications_TextTone() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:TGStr_Notifications_ToneSectionFooter()];
	for (id<TGNotificationToneItem> item in content.tones) {
	    [section1 addRow:[[[[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section1_%@", item.toneId] title:item.title detail:nil copyable:NO] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleSystem detailLines:1 disclosed:NO] checkedWhen:item.selected]];
	}
	[screen addSection:section1];
	return screen;
}

@end
