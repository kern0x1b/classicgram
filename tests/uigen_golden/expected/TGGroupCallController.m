#import "TGGroupCallController.h"
#import "TGGroupCallContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGTableCallSummaryData.h"

@interface TGGroupCallController ()

@property (nonatomic, strong) id<TGGroupCallBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGGroupCallController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGGroupCallBridge>)bridge {
	__block __weak TGGroupCallController *controller = nil;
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
	__weak TGGroupCallController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGGroupCallController *strongSelf = weakSelf;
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
	TGGroupCallContent *content = [self.bridge content];
	BOOL callIsLive = [self.bridge callIsLive];
	NSString *callStatus = [self.bridge callStatus];
	NSString *callTitle = [self.bridge callTitle];
	NSString *speakersFooter = [self.bridge speakersFooter];
	__weak TGGroupCallController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_VoiceChat_Title() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:speakersFooter];
	section1.headerSlotData = [TGTableCallSummaryData dataWithTitle:callTitle status:callStatus live:callIsLive];
	section1.headerSlotHeight = 76;
	for (id<TGGroupCallItem> item in content.speakers) {
	    [section1 addRow:[TGTableRow imageRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.senderId] title:item.name subtitle:item.subtitle image:item.image action:nil]];
	}
	[screen addSection:section1];
	return screen;
}

@end
