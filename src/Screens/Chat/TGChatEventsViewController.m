#import "TGChatEventsViewController.h"

#import "TGChatEventsDataSource.h"
#import "TGChatEventsScreen.h"
#import "TGAlertView.h"
#import "TGHexColour.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTheme.h"

static const CGFloat kTGChatEventsInfoSide = 36.0f;
static const CGFloat kTGChatEventsInfoInset = 14.0f;

@interface TGChatEventsViewController ()

@property (nonatomic, strong) TGChatEventsDataSource *source;
@property (nonatomic, strong) UIButton *infoButton;
@property (nonatomic, strong) id themeChangedObserverToken;

@end

@implementation TGChatEventsViewController

- (instancetype)initWithChatId:(int64_t)chatId {
	TGChatEventsDataSource *source = [[TGChatEventsDataSource alloc] init];
	self = [super initWithBuilder:^{ return TGChatEventsScreenBuild(source); } style:TGChatEventsScreenStyle()];
	if (self) {
		_chatId = chatId;
		self.source = source;
		source.controller = self;
	}
	return self;
}

- (void)dealloc {
	if (self.themeChangedObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.themeChangedObserverToken];
}

- (void)viewDidLoad {
	[super viewDidLoad];

	[self buildInfoButton];

	__weak typeof(self) weakSelf = self;
	self.themeChangedObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:TGThemeChangedNotification
					object:nil
					 queue:nil
				usingBlock:^(NSNotification *note) {
					__strong typeof(weakSelf) strongSelf = weakSelf;
					if (!strongSelf)
						return;
					[strongSelf themeChanged];
				}];

	[self.source start];
}

- (void)buildInfoButton {
	self.infoButton = [UIButton buttonWithType:UIButtonTypeCustom];
	self.infoButton.frame = CGRectMake(0, 0, kTGChatEventsInfoSide, kTGChatEventsInfoSide);
	self.infoButton.autoresizingMask =
		UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleTopMargin;
	self.infoButton.backgroundColor = [UIColor whiteColor];
	self.infoButton.layer.cornerRadius = kTGChatEventsInfoSide / 2;
	self.infoButton.layer.masksToBounds = YES;
	self.infoButton.layer.borderWidth = 1.0f / [UIScreen mainScreen].scale;
	self.infoButton.layer.borderColor = TGColourFromHex(0xd9dde2).CGColor;

	UIImage *icon = [UIImage imageNamed:@"EventsInfo.png"];
	if (icon) {
		[self.infoButton setImage:icon forState:UIControlStateNormal];
	} else {
		[self.infoButton setTitle:@"i" forState:UIControlStateNormal];
		self.infoButton.titleLabel.font = [UIFont boldSystemFontOfSize:18];
		[self.infoButton setTitleColor:TGColourFromHex(0x337acc) forState:UIControlStateNormal];
	}
	[self.infoButton addTarget:self action:@selector(infoButtonPressed)
			  forControlEvents:UIControlEventTouchUpInside];
}

- (void)themeChanged {
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
	self.view.backgroundColor = [[TGTheme shared] listBackgroundColour];
	self.tableView.backgroundColor = self.view.backgroundColor;
	[self.tableView reloadData];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[self.navigationController.view addSubview:self.infoButton];
	[self layoutInfoButton];
}

- (void)viewWillDisappear:(BOOL)animated {
	[super viewWillDisappear:animated];
	[self.infoButton removeFromSuperview];
	[self.source dismissActionSheet];
}

- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];
	if (self.tableView.bounds.size.width != self.source.rowWidth)
		[self refreshScreen];
	[self layoutInfoButton];
}

- (void)layoutInfoButton {
	CGRect bounds = self.navigationController.view.bounds;
	self.infoButton.frame = CGRectMake(bounds.size.width - kTGChatEventsInfoSide - kTGChatEventsInfoInset,
		bounds.size.height - kTGChatEventsInfoSide - kTGChatEventsInfoInset,
		kTGChatEventsInfoSide, kTGChatEventsInfoSide);
}

- (void)infoButtonPressed {
	NSString *text = self.source.broadcastChannel
		? TGStr_Channel_AdminLog_InfoPanelChannelAlertText()
		: TGStr_Channel_AdminLog_InfoPanelAlertText();
	[[[TGAlertView alloc]
		initWithTitle:TGStr_Channel_AdminLog_InfoPanelAlertTitle()
			  message:text
	  cancelButtonTitle:TGStr_Common_OK()
		 okButtonTitle:nil
	   completionBlock:nil] show];
}

@end
