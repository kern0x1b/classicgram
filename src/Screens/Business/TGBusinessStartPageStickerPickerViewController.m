#import "TGBusinessStartPageStickerPickerViewController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGAlertView.h"
#import "TGStickerDerivation.h"
#import "TGStickerPanelView.h"
#import "TGSnackbar.h"
#import "TDLib.h"
#import "TGTheme.h"

@interface TGBusinessStartPageStickerPickerViewController ()

@property (nonatomic, strong) TGStickerPanelView *panel;

@end

@implementation TGBusinessStartPageStickerPickerViewController

- (instancetype)init {
	self = [super init];
	if (self) {
		self.title = TGStr_Message_Sticker();
		self.hidesBottomBarWhenPushed = YES;
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	if ([self respondsToSelector:@selector(setEdgesForExtendedLayout:)])
		self.edgesForExtendedLayout = UIRectEdgeNone;
	self.view.backgroundColor = [[TGTheme shared] listBackgroundColour];

	self.panel = [[TGStickerPanelView alloc] initWithFrame:self.view.bounds];
	self.panel.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	self.panel.suppressesRecentStickerTracking = YES;
	[self.view addSubview:self.panel];

	__weak typeof(self) weakSelf = self;
	self.panel.onStickerPicked = ^(TDSticker *sticker) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (TGStickerCustomEmojiId(sticker) != 0) {
			[[[TGAlertView alloc] initWithTitle:TGStr_Business_Error_InvalidSticker()
										 message:TGStr_Business_Intro_StickerMustNotBeEmoji()
									   delegate:nil
							  cancelButtonTitle:TGStr_Common_OK()
							  otherButtonTitles:nil] show];
			return;
		}
		void (^picked)(TDSticker *) = strongSelf.onPicked;
		if (picked)
			picked(sticker);
		[strongSelf.navigationController popViewControllerAnimated:YES];
	};
	self.panel.onCloseRequested = ^{
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf.navigationController popViewControllerAnimated:YES];
	};
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
}

@end
