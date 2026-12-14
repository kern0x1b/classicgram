#import "TGChatThemeViewController.h"
#import "TGChatThemeListBridge.h"
#import "TGChatThemeModels.h"
#import "TGChatThemeFields.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient.h"
#import "TGClient+AppSettings.h"
#import "TGChatService.h"
#import "TGFriendlyError.h"
#import "TDError.h"
#import "TDLib.h"
#import "TGTheme.h"
#import "TGNotificationCatalog.h"
#import "TGAlertView.h"

static void TGCTComplain(NSString *message) {
	TGAlertView *alertAlloc = [TGAlertView alloc];
	UIAlertView *alert = [alertAlloc initWithTitle:nil
										   message:message
										  delegate:nil
								 cancelButtonTitle:TGStr_Common_OK()
								 otherButtonTitles:nil];
	[alert show];
}

@interface TGChatThemeViewController () <TGChatThemeListHandler> {
	int64_t _chatId;
	id _catalogObserverToken;
}

@property (nonatomic, copy) NSString *peerTitle;
@property (nonatomic, copy) NSString *currentThemeName;
@property (nonatomic, assign) BOOL currentLoaded;
@property (nonatomic, strong) TGChatThemeListBridge *list;

@end

@implementation TGChatThemeViewController

- (instancetype)initWithChatId:(int64_t)chatId title:(NSString *)title {
	TGChatThemeListBridge *list = [[TGChatThemeListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	_chatId = chatId;
	_peerTitle = [title copy];
	_list = list;
	list.handler = self;
	return self;
}

- (void)buildTitleView {
	UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 200, 36)];

	UILabel *name = [[UILabel alloc] initWithFrame:CGRectMake(0, self.peerTitle.length ? 1 : 8, 200, 20)];
	name.text = TGStr_Conversation_Theme_Title();
	name.font = [UIFont boldSystemFontOfSize:16];
	name.textColor = [[TGTheme shared] barTitleColour];
	name.backgroundColor = [UIColor clearColor];
	name.textAlignment = NSTextAlignmentCenter;
	[header addSubview:name];

	if (self.peerTitle.length) {
		UILabel *subtitle = [[UILabel alloc] initWithFrame:CGRectMake(0, 21, 200, 14)];
		subtitle.font = [UIFont boldSystemFontOfSize:12];
		subtitle.textColor = [UIColor colorWithRed:0xe0 / 255.0f green:0xee / 255.0f
											  blue:0xfd / 255.0f
											 alpha:1.0f];
		subtitle.backgroundColor = [UIColor clearColor];
		subtitle.textAlignment = NSTextAlignmentCenter;
		subtitle.adjustsFontSizeToFitWidth = YES;
		subtitle.minimumScaleFactor = 0.7f;
		subtitle.text = TGStr_Conversation_Theme_Subtitle(self.peerTitle);
		[header addSubview:subtitle];
	}

	self.navigationItem.titleView = header;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self buildTitleView];
	__weak typeof(self) weakSelf = self;
	_catalogObserverToken = [TGChatAppearanceCatalogDidChange observe:^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.list.models = [strongSelf themeModels];
		[strongSelf refreshScreen];
	}];
}

- (void)dealloc {
	if (_catalogObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_catalogObserverToken];
}

- (NSArray *)themeModels {
	NSMutableArray *models = [NSMutableArray array];
	[models addObject:@{@"name": @""}];
	for (NSString *name in [TGChatService emojiChatThemeNames])
		[models addObject:@{@"name": name}];
	return models;
}

- (void)loadModelsWithCompletion:(void (^)(TGChatThemeModels *container, NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[TGChatService chatWithChatId:_chatId completion:^(TDChat *chat, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf) {
			TGChatThemeModels *container = [[TGChatThemeModels alloc] init];
			completion(container, [NSError errorWithDomain:@"TGChatTheme" code:1 userInfo:nil]);
			return;
		}
		if (error) {
			TGCTComplain(TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()));
			TGChatThemeModels *container = [[TGChatThemeModels alloc] init];
			completion(container, [NSError errorWithDomain:@"TGChatTheme" code:error.code userInfo:nil]);
			return;
		}
		NSString *name = chat.theme.kind == TDChatThemeKindChatThemeEmoji ? ((TDChatThemeEmoji *)chat.theme).name : nil;
		strongSelf.currentThemeName = name.length ? name : nil;
		strongSelf.currentLoaded = YES;
		TGChatThemeModels *container = [[TGChatThemeModels alloc] init];
		container.models = [strongSelf themeModels];
		completion(container, nil);
	}];
}

- (BOOL)isSelectedModel:(NSDictionary *)model {
	if (!self.currentLoaded)
		return NO;
	NSString *name = model[@"name"];
	return name.length ? [name isEqualToString:self.currentThemeName] : !self.currentThemeName.length;
}

- (void)selectModel:(NSDictionary *)model {
	[self applyTheme:model[@"name"]];
}

- (void)applyTheme:(NSString *)name {
	if (!self.currentLoaded)
		return;
	if ([name isEqualToString:self.currentThemeName])
		return;

	NSString *previous = self.currentThemeName;
	self.currentThemeName = name;
	[self refreshScreen];

	__weak typeof(self) weakSelf = self;
	TDInputChatTheme *theme = name.length ? [[TDInputChatThemeEmoji alloc] initWithName:name] : nil;
	[TGChatService setChatThemeWithChatId:_chatId theme:theme completion:^(__unused TDOk *ok, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!error || !strongSelf)
			return;
		strongSelf.currentThemeName = previous;
		[strongSelf refreshScreen];
		TGCTComplain(TGStr_Conversation_Theme_CouldNotBeSet());
	}];
}

@end
