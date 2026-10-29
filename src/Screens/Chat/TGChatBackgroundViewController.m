#import "TGChatBackgroundViewController.h"
#import "TGChatBackgroundScreen.h"
#import "TGTableRow.h"
#import "TGActionSheet.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient.h"
#import "TGClient+AppSettings.h"
#import "TGClient+Premium.h"
#import "TDError.h"
#import "TDLib.h"
#import "TGAppSettingsBackground.h"
#import "TGHexColour.h"

static void TGCBComplain(NSString *message) {
	UIAlertView *alert = [UIAlertView alloc];
	alert = [alert initWithTitle:nil message:message
						delegate:nil
			   cancelButtonTitle:TGStr_Common_OK()
			   otherButtonTitles:nil];
	[alert show];
}

static NSString *TGCBTitleForRow(TDBackground *background, NSInteger index) {
	TDBackgroundTypeKind kind = background.type.kind;
	if (kind == TDBackgroundTypeKindBackgroundTypeFill) {
		int32_t top = 0;
		int32_t bottom = 0;
		NSInteger rotation = 0;
		BOOL gradient = TGASFillEnds(TGASBackgroundFill(background), &top, &bottom, &rotation) && top != bottom;
		return gradient ? TGStr_Wallpaper_Gradient() : TGStr_Wallpaper_SolidColour();
	}
	if (kind == TDBackgroundTypeKindBackgroundTypePattern)
		return TGStr_Wallpaper_PatternNumbered((long)(index + 1));
	if (background.name.length)
		return background.name;
	return TGStr_Wallpaper_PhotographNumbered((long)(index + 1));
}

static UIImage *TGCBFillSwatch(int32_t top) {
	CGRect rect = CGRectMake(0, 0, 28, 28);
	UIGraphicsBeginImageContextWithOptions(rect.size, YES, 0.0f);
	[TGColourFromHex((unsigned int)top) setFill];
	UIRectFill(rect);
	UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
	UIGraphicsEndImageContext();
	return image;
}

@interface TGChatBackgroundViewController () <UIActionSheetDelegate,
	UIImagePickerControllerDelegate, UINavigationControllerDelegate, TGChatBackgroundScreenSource>
@property (nonatomic, assign) int64_t chatId;
@property (nonatomic, strong) NSArray<TDBackground *> *backgrounds;
@property (nonatomic, assign) BOOL backgroundsLoaded;
@property (nonatomic, assign) BOOL backgroundsFailed;
@property (nonatomic, strong) NSString *currentBackgroundId;
@property (nonatomic, assign) BOOL currentLoaded;
@property (nonatomic, assign) BOOL blurred;
@property (nonatomic, strong) TDBackground *pendingRow;
@property (nonatomic, strong) NSString *pendingCustomPhotoPath;
@end

@implementation TGChatBackgroundViewController

- (instancetype)initWithChatId:(int64_t)chatId title:(NSString *)title {
	__block __weak TGChatBackgroundViewController *source = nil;
	self = [super initWithBuilder:^{ return TGChatBackgroundScreenBuild(source); } style:TGChatBackgroundScreenStyle()];
	if (!self)
		return nil;
	source = self;
	_chatId = chatId;
	_backgrounds = @[];
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self reload];
}

- (void)reload {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] installedBackgroundsForDarkTheme:NO completion:^(NSArray<TDBackground *> *backgrounds, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			strongSelf.backgroundsFailed = YES;
			strongSelf.backgroundsLoaded = YES;
			[strongSelf refreshScreen];
			return;
		}
		strongSelf.backgroundsFailed = NO;
		strongSelf.backgrounds = backgrounds ?: @[];
		strongSelf.backgroundsLoaded = YES;
		[strongSelf refreshScreen];
	}];
	[[TGClient shared] chatBackgroundForChat:self.chatId
								  completion:^(TDBackground *row, NSInteger dimming, TDError *error) {
									  __strong typeof(weakSelf) strongSelf = weakSelf;
									  if (!strongSelf)
										  return;
									  strongSelf.currentBackgroundId = row ? TGASBackgroundIdentifier(row) : nil;
									  strongSelf.currentLoaded = YES;
									  strongSelf.blurred = TGASIsBlurred(row);
									  [strongSelf refreshScreen];
								  }];
}

- (BOOL)backgroundsPending {
	return !self.backgroundsLoaded;
}

- (NSArray *)backgroundRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	[self.backgrounds enumerateObjectsUsingBlock:^(TDBackground *row, NSUInteger index, BOOL *stop) {
		int32_t top = 0;
		int32_t bottom = 0;
		NSInteger rotation = 0;
		UIImage *swatch = TGASFillEnds(TGASBackgroundFill(row), &top, &bottom, &rotation) ? TGCBFillSwatch(top) : nil;
		NSString *rowId = TGASBackgroundIdentifier(row);
		BOOL checked = self.currentLoaded && self.currentBackgroundId.length && [self.currentBackgroundId isEqualToString:rowId];
		TGTableRow *tableRow = [TGTableRow imageRowWithIdentifier:[NSString stringWithFormat:@"background.%lu", (unsigned long)index]
															title:TGCBTitleForRow(row, (NSInteger)index)
														 subtitle:nil
															image:swatch
														   action:nil];
		tableRow = [tableRow styledWithTitleStyle:TGTableTextStyleSystem detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:NO];
		[rows addObject:[[tableRow tappedWith:^{ [weakSelf tapBackgroundAtIndex:index]; }] checkedWhen:checked]];
	}];
	return rows;
}

- (void)setCustomBackground {
	[self presentCustomPhotoPicker];
}

- (void)resetBackground {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] resetChatBackgroundForChat:self.chatId completion:^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			TGCBComplain(TGStr_Chat_WallpaperCouldNotBeReset());
			return;
		}
		strongSelf.currentBackgroundId = nil;
		[strongSelf refreshScreen];
	}];
}

- (void)tapBackgroundAtIndex:(NSUInteger)index {
	if (index >= self.backgrounds.count)
		return;

	self.pendingRow = self.backgrounds[index];

	if (![[TGClient shared] isPremiumAccount]) {
		[self applyPendingRowOnlyForSelf:YES];
		return;
	}

	UIActionSheet *sheet = [[UIActionSheet alloc] initWithTitle:nil delegate:self
											  cancelButtonTitle:TGStr_Common_Cancel()
										 destructiveButtonTitle:nil
											  otherButtonTitles:TGStr_Wallpaper_ApplyForMe(),
		TGStr_Wallpaper_ApplyForBoth(), nil];
	UITableViewCell *cell = [self.tableView cellForRowAtIndexPath:[NSIndexPath indexPathForRow:(NSInteger)index inSection:1]];
	[sheet tg_showFromRect:cell.frame inView:self.tableView];
}

- (void)actionSheet:(UIActionSheet *)sheet clickedButtonAtIndex:(NSInteger)index {
	if (index == sheet.cancelButtonIndex) {
		self.pendingRow = nil;
		if (self.pendingCustomPhotoPath) {
			[[NSFileManager defaultManager] removeItemAtPath:self.pendingCustomPhotoPath error:NULL];
			self.pendingCustomPhotoPath = nil;
		}
		return;
	}
	[self applyPendingRowOnlyForSelf:(index == 0)];
}

- (void)applyPendingRowOnlyForSelf:(BOOL)onlyForSelf {
	NSString *customPath = self.pendingCustomPhotoPath;
	self.pendingCustomPhotoPath = nil;
	if (customPath) {
		__weak typeof(self) weakSelf = self;
		[[TGClient shared] setChatBackgroundAtPath:customPath blurred:self.blurred forChat:self.chatId
									   onlyForSelf:onlyForSelf
										completion:^(TDError *error, BOOL premiumRequired) {
											[[NSFileManager defaultManager] removeItemAtPath:customPath error:NULL];
											__strong typeof(weakSelf) strongSelf = weakSelf;
											if (!strongSelf)
												return;
											if (error) {
												NSString *complaint = premiumRequired
													? TGStr_Chat_WallpaperBothSidesNeedsPremium()
													: TGStr_Chat_WallpaperCouldNotBeSet();
												TGCBComplain(complaint);
												return;
											}
											strongSelf.currentBackgroundId = nil;
											[strongSelf reload];
										}];
		return;
	}

	TDBackground *row = self.pendingRow;
	self.pendingRow = nil;
	if (!row)
		return;

	NSString *rowId = TGASBackgroundIdentifier(row);
	__weak typeof(self) weakSelf = self;
	TGClient *client = [TGClient shared];
	[client setChatBackground:row blurred:self.blurred forChat:self.chatId
				  onlyForSelf:onlyForSelf
				   completion:^(TDError *error, BOOL premiumRequired) {
					   __strong typeof(weakSelf) strongSelf = weakSelf;
					   if (!strongSelf)
						   return;
					   if (error) {
						   NSString *premium = TGStr_Chat_WallpaperBothSidesNeedsPremium();
						   TGCBComplain(premiumRequired ? premium : TGStr_Chat_WallpaperCouldNotBeSet());
						   return;
					   }
					   strongSelf.currentBackgroundId = rowId;
					   [strongSelf refreshScreen];
				   }];
}

- (void)presentCustomPhotoPicker {
	if (![UIImagePickerController isSourceTypeAvailable:
				UIImagePickerControllerSourceTypePhotoLibrary]) {
		TGCBComplain(TGStr_Chat_ThereIsNoPhotoLibraryOn());
		return;
	}
	UIImagePickerController *picker = [[UIImagePickerController alloc] init];
	picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
	picker.delegate = self;
	[self presentViewController:picker animated:YES completion:nil];
}

- (UIImage *)wallpaperSizedImage:(UIImage *)image {
	CGSize size = image.size;
	if (size.width < 1 || size.height < 1)
		return image;
	CGFloat limit = 960.0f;
	CGFloat scale = MIN(1.0f, MIN(limit / size.width, limit / size.height));
	if (scale >= 1.0f)
		return image;

	CGSize target = CGSizeMake(floor(size.width * scale), floor(size.height * scale));
	UIGraphicsBeginImageContextWithOptions(target, YES, 1.0f);
	[image drawInRect:CGRectMake(0, 0, target.width, target.height)];
	UIImage *scaled = UIGraphicsGetImageFromCurrentImageContext();
	UIGraphicsEndImageContext();
	return scaled ?: image;
}

- (void)imagePickerController:(UIImagePickerController *)picker
	didFinishPickingMediaWithInfo:(NSDictionary *)info {
	[picker dismissViewControllerAnimated:YES completion:nil];
	UIImage *image = info[UIImagePickerControllerOriginalImage];
	if (!image)
		return;

	UIImage *sized = [self wallpaperSizedImage:image];
	NSData *jpeg = UIImageJPEGRepresentation(sized, 0.8f);
	NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:
			[NSString stringWithFormat:@"chat-wallpaper-%.0f.jpg",
				[[NSDate date] timeIntervalSince1970] * 1000]];
	if (!jpeg || ![jpeg writeToFile:path atomically:YES]) {
		TGCBComplain(TGStr_Settings_ThePictureIsInPlaceOn());
		return;
	}

	self.pendingCustomPhotoPath = path;
	if (![[TGClient shared] isPremiumAccount]) {
		[self applyPendingRowOnlyForSelf:YES];
		return;
	}

	UIActionSheet *sheet = [[UIActionSheet alloc] initWithTitle:nil delegate:self
											  cancelButtonTitle:TGStr_Common_Cancel()
										 destructiveButtonTitle:nil
											  otherButtonTitles:TGStr_Wallpaper_ApplyForMe(),
		TGStr_Wallpaper_ApplyForBoth(), nil];
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.navigationController.view.bounds), CGRectGetMidY(self.navigationController.view.bounds), 1, 1) inView:self.navigationController.view];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
	[picker dismissViewControllerAnimated:YES completion:nil];
}

@end
