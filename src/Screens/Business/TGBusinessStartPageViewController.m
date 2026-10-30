#import "TGBusinessStartPageViewController.h"
#import "TGBusinessStartPageScreen.h"
#import "TGLocalization.h"
#import "TDError.h"
#import "TGStrings.h"
#import "TGBusinessService.h"
#import "TGBusinessStartPageStickerPickerViewController.h"
#import "TDLib.h"
#import "TGSnackbar.h"
#import "TGFormSaveState.h"

@interface TGBusinessStartPageViewController () <TGBusinessStartPageScreenSource>

@property (nonatomic, copy) NSString *titleText;
@property (nonatomic, copy) NSString *messageText;
@property (nonatomic, strong) TDSticker *sticker;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end

@implementation TGBusinessStartPageViewController

- (instancetype)init {
	self = [super init];
	if (self)
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	__weak typeof(self) weakSelf = self;
	[TGBusinessService businessSettingsWithCompletion:^(TDBusinessInfo *info, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			[TGSnackbar showInView:strongSelf.navigationController.view
							  text:TGStr_Toast_CouldNotLoadBusinessSettings()
						   seconds:2
						  onCommit:nil];
			strongSelf.loadFailed = YES;
			[strongSelf refreshScreen];
			return;
		}
		TDBusinessStartPage *page = info.startPage;
		strongSelf.titleText = page.title ?: @"";
		strongSelf.messageText = page.message ?: @"";
		strongSelf.sticker = page.sticker;
		strongSelf.loaded = YES;
		[strongSelf refreshScreen];
	}];
}

- (BOOL)canSave {
	return TGFormCanSave(self.loaded, self.loadFailed, NO);
}

- (BOOL)hasSticker {
	return self.sticker != nil;
}

- (NSString *)stickerText {
	NSString *emoji = self.sticker.emoji;
	return emoji.length ? emoji : TGStr_GroupInfo_SharedMediaNone();
}

- (void)pickSticker {
	TGBusinessStartPageStickerPickerViewController *picker = [[TGBusinessStartPageStickerPickerViewController alloc] init];
	__weak typeof(self) weakSelf = self;
	picker.onPicked = ^(TDSticker *sticker) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.sticker = sticker;
		[strongSelf refreshScreen];
	};
	[self.navigationController pushViewController:picker animated:YES];
}

- (void)removeSticker {
	self.sticker = nil;
	[self refreshScreen];
}

- (void)save {
	[self.view endEditing:YES];
	NSString *title = [self.titleText stringByTrimmingCharactersInSet:
			[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	NSString *message = [self.messageText stringByTrimmingCharactersInSet:
			[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if (title.length == 0 && message.length == 0) {
		[self commitTitle:nil message:nil];
		return;
	}
	[self commitTitle:title message:message];
}

- (void)commitTitle:(NSString *)title message:(NSString *)message {
	__weak typeof(self) weakSelf = self;
	[TGBusinessService setBusinessStartPageTitle:title message:message sticker:self.sticker completion:^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			[TGSnackbar showInView:strongSelf.navigationController.view
							  text:TGStr_Toast_CouldNotSaveStartPage()
						   seconds:2
						  onCommit:nil];
			return;
		}
		[TGSnackbar showInView:strongSelf.navigationController.view
						  text:TGStr_Toast_StartPageSaved()
					   seconds:2
					  onCommit:nil];
		[strongSelf.navigationController popViewControllerAnimated:YES];
	}];
}

@end
