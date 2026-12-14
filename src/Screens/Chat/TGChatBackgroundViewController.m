#import "TGChatBackgroundViewController.h"
#import "TGChatBackgroundListBridge.h"
#import "TGChatBackgroundModels.h"
#import "TGChatBackgroundFields.h"
#import "TGActionSheet.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient.h"
#import "TGClient+Premium.h"
#import "TGChatService.h"
#import "TGFriendlyError.h"
#import "TGSettingsService.h"
#import "TDError.h"
#import "TDLib.h"
#import "TGAppSettingsBackground.h"
#import "TGHexColour.h"
#import "TGAlertView.h"
#import "TGImageRender.h"
#import "TGImageStaging.h"

static UIImage *TGCBWallpaperSizedImage(UIImage *image) {
	CGSize size = image.size;
	if (size.width < 1 || size.height < 1)
		return image;
	CGFloat limit = 960.0f;
	CGFloat scale = MIN(1.0f, MIN(limit / size.width, limit / size.height));
	if (scale >= 1.0f)
		return image;

	CGSize target = CGSizeMake(floor(size.width * scale), floor(size.height * scale));
	UIImage *scaled = TGRenderImage(target, YES, 1.0f, ^{
		[image drawInRect:CGRectMake(0, 0, target.width, target.height)];
	});
	return scaled ?: image;
}

static void TGCBComplain(NSString *message) {
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:nil message:message
						delegate:nil
			   cancelButtonTitle:TGStr_Common_OK()
			   otherButtonTitles:nil];
	[alert show];
}

static BOOL TGCBErrorNeedsPremium(TDError *error) {
	return [error.message rangeOfString:@"PREMIUM" options:NSCaseInsensitiveSearch].location != NSNotFound;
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
	UIImage *image = TGRenderImage(rect.size, YES, 0.0f, ^{
		[TGColourFromHex((unsigned int)top) setFill];
		UIRectFill(rect);
	});
	return image;
}

@interface TGChatBackgroundViewController () <UIActionSheetDelegate,
	UIImagePickerControllerDelegate, UINavigationControllerDelegate, TGChatBackgroundListHandler>
@property (nonatomic, strong) TGChatBackgroundListBridge *list;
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
	TGChatBackgroundListBridge *list = [[TGChatBackgroundListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	_list = list;
	list.handler = self;
	_chatId = chatId;
	_backgrounds = @[];
	return self;
}

- (void)reload {
	__weak typeof(self) weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		[strongSelf refreshScreen];
	}];
}

- (void)loadModelsWithCompletion:(void (^)(TGChatBackgroundModels *container, NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService installedBackgroundsWithForDarkTheme:NO completion:^(TDBackgrounds *result, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			strongSelf.backgroundsFailed = YES;
			strongSelf.backgroundsLoaded = YES;
			TGChatBackgroundModels *container = [[TGChatBackgroundModels alloc] init];
			container.models = [strongSelf backgroundModels];
			completion(container, nil);
			return;
		}
		strongSelf.backgroundsFailed = NO;
		strongSelf.backgrounds = result.backgrounds;
		strongSelf.backgroundsLoaded = YES;
		TGChatBackgroundModels *container = [[TGChatBackgroundModels alloc] init];
		container.models = [strongSelf backgroundModels];
		completion(container, nil);
	}];
	[TGChatService chatWithChatId:self.chatId completion:^(TDChat *chat, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			TGCBComplain(TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()));
			return;
		}
		TDBackground *row = chat.background.background;
		strongSelf.currentBackgroundId = row ? TGASBackgroundIdentifier(row) : nil;
		strongSelf.currentLoaded = YES;
		strongSelf.blurred = TGASIsBlurred(row);
		[strongSelf refreshListModels];
	}];
}

- (BOOL)backgroundsPending {
	return !self.backgroundsLoaded;
}

- (NSArray *)backgroundModels {
	NSMutableArray *models = [NSMutableArray array];
	for (NSUInteger index = 0; index < self.backgrounds.count; index++) {
		TDBackground *row = self.backgrounds[index];
		int32_t top = 0;
		int32_t bottom = 0;
		NSInteger rotation = 0;
		UIImage *swatch = TGASFillEnds(TGASBackgroundFill(row), &top, &bottom, &rotation) ? TGCBFillSwatch(top) : nil;
		NSString *rowId = TGASBackgroundIdentifier(row);
		BOOL checked = self.currentLoaded && self.currentBackgroundId.length && [self.currentBackgroundId isEqualToString:rowId];
		NSMutableDictionary *model = [NSMutableDictionary dictionaryWithDictionary:@{
			@"identifier": rowId,
			@"title": TGCBTitleForRow(row, (NSInteger)index),
			@"checked": @(checked)}];
		if (swatch)
			model[@"image"] = swatch;
		[models addObject:model];
	}
	return models;
}

- (void)refreshListModels {
	self.list.models = [self backgroundModels];
	[self refreshScreen];
}

- (TDBackground *)backgroundWithIdentifier:(NSString *)identifier {
	for (TDBackground *row in self.backgrounds)
		if ([TGASBackgroundIdentifier(row) isEqualToString:identifier])
			return row;
	return nil;
}

#pragma mark - selection

- (void)selectModel:(NSDictionary *)model {
	NSString *identifier = TGChatBackgroundIdentifier(model[@"identifier"]);
	TDBackground *row = [self backgroundWithIdentifier:identifier];
	if (!row)
		return;
	self.pendingRow = row;

	if (![TGSettingsService isPremiumAccount]) {
		[self applyPendingRowOnlyForSelf:YES];
		return;
	}

	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:nil delegate:self
										  cancelButtonTitle:TGStr_Common_Cancel()
									 destructiveButtonTitle:nil
										  otherButtonTitles:TGStr_Wallpaper_ApplyForMe(),
		TGStr_Wallpaper_ApplyForBoth(), nil];
	CGRect rect = [self rectForRowWithIdentifier:[NSString stringWithFormat:@"backgrounds_%@", identifier]];
	if (CGRectIsNull(rect) || CGRectIsEmpty(rect))
		rect = CGRectMake(CGRectGetMidX(self.tableView.bounds), CGRectGetMidY(self.tableView.bounds), 1, 1);
	[sheet tg_showFromRect:rect inView:self.tableView];
}

#pragma mark - actions

- (void)setCustomBackground {
	[self presentCustomPhotoPicker];
}

- (void)resetBackground {
	__weak typeof(self) weakSelf = self;
	[TGChatService deleteChatBackgroundWithChatId:self.chatId restorePrevious:NO completion:^(__unused TDOk *ok, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			TGCBComplain(TGStr_Chat_WallpaperCouldNotBeReset());
			return;
		}
		strongSelf.currentBackgroundId = nil;
		[strongSelf refreshListModels];
	}];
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
		[TGChatService setChatBackgroundAtPath:customPath blurred:self.blurred forChat:self.chatId onlyForSelf:onlyForSelf completion:^(__unused TDOk *ok, TDError *error) {
			[[NSFileManager defaultManager] removeItemAtPath:customPath error:NULL];
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error) {
				NSString *complaint = TGCBErrorNeedsPremium(error)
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
	[TGChatService setChatBackground:row blurred:self.blurred forChat:self.chatId onlyForSelf:onlyForSelf completion:^(__unused TDOk *ok, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			NSString *premium = TGStr_Chat_WallpaperBothSidesNeedsPremium();
			TGCBComplain(TGCBErrorNeedsPremium(error) ? premium : TGStr_Chat_WallpaperCouldNotBeSet());
			return;
		}
		strongSelf.currentBackgroundId = rowId;
		[strongSelf refreshListModels];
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

- (void)imagePickerController:(UIImagePickerController *)picker
 	didFinishPickingMediaWithInfo:(NSDictionary *)info {
	[picker dismissViewControllerAnimated:YES completion:nil];
	UIImage *image = info[UIImagePickerControllerOriginalImage];
	if (!image)
		return;

	NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:
			[NSString stringWithFormat:@"chat-wallpaper-%.0f.jpg",
				[[NSDate date] timeIntervalSince1970] * 1000]];
	__weak typeof(self) weakSelf = self;
	TGStageEncodedFile(^NSData * {
		return UIImageJPEGRepresentation(TGCBWallpaperSizedImage(image), 0.8f);
	}, path, ^(NSString *staged) {
		[weakSelf applyPickedPhotoAtPath:staged];
	});
}

- (void)applyPickedPhotoAtPath:(NSString *)path {
	if (!path) {
		TGCBComplain(TGStr_Settings_ThePictureIsInPlaceOn());
		return;
	}
	if (!self.navigationController) {
		[[NSFileManager defaultManager] removeItemAtPath:path error:NULL];
		return;
	}

	self.pendingCustomPhotoPath = path;
	if (![TGSettingsService isPremiumAccount]) {
		[self applyPendingRowOnlyForSelf:YES];
		return;
	}

	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:nil delegate:self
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
