#import "TGChatThemeViewController.h"
#import "TGChatThemeScreen.h"
#import "TGTableRow.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient.h"
#import "TGClient+AppSettings.h"
#import "TDError.h"
#import "TGTheme.h"

static void TGCTComplain(NSString *message) {
	UIAlertView *alertAlloc = [UIAlertView alloc];
	UIAlertView *alert = [alertAlloc initWithTitle:nil
										   message:message
										  delegate:nil
								 cancelButtonTitle:TGStr_Common_OK()
								 otherButtonTitles:nil];
	[alert show];
}

@interface TGChatThemeViewController () <TGChatThemeScreenSource> {
	int64_t _chatId;
}

@property (nonatomic, copy) NSString *peerTitle;
@property (nonatomic, copy) NSString *currentThemeName;
@property (nonatomic, assign) BOOL currentLoaded;

@end

@implementation TGChatThemeViewController

- (instancetype)initWithChatId:(int64_t)chatId title:(NSString *)title {
	__block __weak TGChatThemeViewController *source = nil;
	self = [super initWithBuilder:^{ return TGChatThemeScreenBuild(source); } style:TGChatThemeScreenStyle()];
	if (!self)
		return nil;
	source = self;
	_chatId = chatId;
	_peerTitle = [title copy];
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
	[[NSNotificationCenter defaultCenter] addObserver:self
											 selector:@selector(catalogChanged:)
												 name:TGChatAppearanceCatalogDidChangeNotification
											   object:nil];
	[self loadCurrentTheme];
}

- (void)dealloc {
	[[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)catalogChanged:(NSNotification *)note {
	[self refreshScreen];
}

- (void)loadCurrentTheme {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] chatThemeEmojiForChat:_chatId completion:^(NSString *emoji, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.currentThemeName = emoji;
		strongSelf.currentLoaded = YES;
		[strongSelf refreshScreen];
	}];
}

- (NSArray *)themeRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];

	TGTableRow *none = [[TGTableRow subtitleRowWithIdentifier:@"theme.none"
														title:TGStr_Conversation_Theme_NoTheme()
													 subtitle:nil
													   action:nil]
		styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:NO];
	[rows addObject:[[none tappedWith:^{ [weakSelf applyTheme:@""]; }]
		checkedWhen:self.currentLoaded && !self.currentThemeName.length]];

	NSArray *themes = [[TGClient shared] emojiChatThemeRows];
	[themes enumerateObjectsUsingBlock:^(NSDictionary *theme, NSUInteger index, BOOL *stop) {
		NSString *name = theme[@"name"];
		TGTableRow *row = [[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"theme.%lu", (unsigned long)index]
														   title:name
														subtitle:nil
														  action:nil]
			styledWithTitleStyle:TGTableTextStyleRegular24 detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:NO];
		[rows addObject:[[row tappedWith:^{ [weakSelf applyTheme:name]; }]
			checkedWhen:self.currentLoaded && [self.currentThemeName isEqualToString:name]]];
	}];
	return rows;
}

- (void)applyTheme:(NSString *)name {
	if (!self.currentLoaded)
		return;
	if ([name isEqualToString:self.currentThemeName ?: @""])
		return;

	NSString *previous = self.currentThemeName;
	self.currentThemeName = name;
	[self refreshScreen];

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] setChatThemeName:name forChat:_chatId completion:^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!error || !strongSelf)
			return;
		strongSelf.currentThemeName = previous;
		[strongSelf refreshScreen];
		TGCTComplain(TGStr_Conversation_Theme_CouldNotBeSet());
	}];
}

@end
