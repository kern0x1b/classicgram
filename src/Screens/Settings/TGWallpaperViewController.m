#import "TGWallpaperViewController.h"
#import "TGWallpaperScreen.h"
#import "TGWallpaperGradientViewController.h"
#import "TGWallpaperListText.h"
#import "TGWallpaperRowText.h"
#import "TGActionSheet.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGCapabilities.h"
#import "TGClient.h"
#import "TGComplaintAlert.h"
#import "TGFileDownloadService.h"
#import "TGHexColour.h"
#import "TGImageDecode.h"
#import "TGLocalization.h"
#import "TGSettingsService.h"
#import "TGSettingsViewControllerInternal.h"
#import "TGStrings.h"
#import "TGTableRow.h"
#import "TGTheme.h"
#import "TGThemeGeometry.h"

static NSArray *TGWallpaperBuiltinNames(void) {
	return @[ TGStr_WallpaperPreview_Pattern(),
		TGStr_Wallpaper_BuiltinBoards(),
		TGStr_Wallpaper_BuiltinUmbrella(),
		TGStr_Wallpaper_BuiltinSkyline(),
		TGStr_Wallpaper_BuiltinMountains() ];
}

static NSString *TGWallpaperBuiltinFileAtIndex(NSInteger index) {
	return [NSString stringWithFormat:@"builtin-wallpaper-%d", (int)index];
}

@interface TGWallpaperViewController () <TGWallpaperScreenSource, UIActionSheetDelegate, UIAlertViewDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate>

@property (nonatomic, strong) NSArray *backgrounds;
@property (nonatomic, assign) BOOL backgroundsLoaded;
@property (nonatomic, assign) BOOL backgroundsFailed;
@property (nonatomic, assign) BOOL wallpaperBlurred;
@property (nonatomic, strong) UIImage *wallpaperOriginal;
@property (nonatomic, strong) NSString *wallpaperBackgroundId;
@property (nonatomic, assign) BOOL wallpaperBackgroundIsMoving;
@property (nonatomic, strong) NSDictionary *pressedBackground;
@property (nonatomic, strong) UIPopoverController *pickerPopover;
@property (nonatomic, strong) id defaultBackgroundObserverToken;

@end

@implementation TGWallpaperViewController

- (instancetype)init {
	__block __weak TGWallpaperViewController *source = nil;
	self = [super initWithBuilder:^{ return TGWallpaperScreenBuild(source); } style:TGWallpaperScreenStyle()];
	if (!self)
		return nil;
	source = self;
	_backgrounds = @[];
	_wallpaperBlurred = [[NSUserDefaults standardUserDefaults] boolForKey:TGSettingsWallpaperBlurKey];
	return self;
}

- (void)dealloc {
	if (_defaultBackgroundObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_defaultBackgroundObserverToken];
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self loadWallpaperPage];
	__weak typeof(self) weakSelf = self;
	self.defaultBackgroundObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:TGChatBackgroundDidChangeNotification
					object:nil
					 queue:[NSOperationQueue mainQueue]
				usingBlock:^(NSNotification *note) {
					TGWallpaperViewController *strongSelf = weakSelf;
					if (!strongSelf)
						return;
					if (note.object)
						return;
					if (!strongSelf.isViewLoaded || !strongSelf.view.window)
						return;
					[strongSelf loadWallpaperPage];
				}];
}

+ (NSArray *)wallpaperColourNames {
	return @[ TGStr_Wallpaper_ColourSlate(),
		TGStr_Wallpaper_ColourSky(),
		TGStr_Wallpaper_ColourSand(),
		TGStr_Wallpaper_ColourMoss(),
		TGStr_Wallpaper_ColourCharcoal() ];
}

+ (NSArray *)wallpaperColourValues {
	static NSArray *values = nil;
	if (!values)
		values = @[ @0x33424f, @0x6ba8d6, @0xd8c8a8, @0x6f8f6a, @0x2b2b2b ];
	return values;
}

+ (NSArray *)wallpaperGradientNames {
	return @[ TGStr_Wallpaper_GradientDusk(),
		TGStr_Wallpaper_GradientSea(),
		TGStr_Wallpaper_GradientPaper() ];
}

+ (NSArray *)wallpaperGradientValues {
	static NSArray *values = nil;
	if (!values)
		values = @[ @[ @0x3b4c68, @0x8a5f7a ],
			@[ @0x2f6f8f, @0x7fc3c8 ],
			@[ @0xf0e6d2, @0xcfbfa0 ] ];
	return values;
}

- (void)loadWallpaperPage {
	self.wallpaperBackgroundId = [TGTheme shared].defaultBackgroundId;
	__weak typeof(self) weakSelf = self;
	[TGSettingsService installedBackgroundsForDarkTheme:NO completion:^(NSArray *backgrounds, BOOL failed) {
		weakSelf.backgroundsFailed = failed;
		if (!failed)
			weakSelf.backgrounds = [backgrounds isKindOfClass:[NSArray class]]
				? backgrounds
				: @[];
		weakSelf.backgroundsLoaded = YES;
		weakSelf.wallpaperBackgroundId = [TGTheme shared].defaultBackgroundId;
		[weakSelf refreshScreen];
	}];
}

- (NSArray *)chooserRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	TGTableRow *custom = [TGTableRow disclosureRowWithIdentifier:@"chooser.custom"
		title:TGStr_Wallpaper_SetCustomBackground()
		detail:[TGTheme shared].wallpaper ? TGStr_Wallpaper_Set() : TGStr_Stickers_SuggestNone()
		action:^{
			[weakSelf presentWallpaperPicker];
		}];
	[rows addObject:[custom styledWithTitleStyle:TGTableTextStyleBold17
		detailStyle:TGTableTextStyleSystem
		detailLines:1
		disclosed:YES]];
	TGTableRow *colour = [TGTableRow disclosureRowWithIdentifier:@"chooser.colour"
		title:TGStr_Wallpaper_SetColor()
		detail:@""
		action:^{
			[weakSelf showWallpaperColourSheet];
		}];
	[rows addObject:[colour styledWithTitleStyle:TGTableTextStyleBold17
		detailStyle:TGTableTextStyleSystem
		detailLines:1
		disclosed:YES]];
	TGTableRow *gradient = [TGTableRow disclosureRowWithIdentifier:@"chooser.gradient"
		title:TGStr_Wallpaper_Gradient()
		detail:@""
		action:^{
			[weakSelf pushWallpaperGradientScreen];
		}];
	[rows addObject:[gradient styledWithTitleStyle:TGTableTextStyleBold17
		detailStyle:TGTableTextStyleSystem
		detailLines:1
		disclosed:YES]];
	TGTableRow *blur = [TGTableRow switchRowWithIdentifier:@"chooser.blur"
		title:TGStr_Story_Editor_Blur_Title()
		on:self.wallpaperBlurred
		changed:^(BOOL on) {
			[weakSelf changeWallpaperBlurred:on];
		}];
	[rows addObject:[blur styledWithTitleStyle:TGTableTextStyleBold17
		detailStyle:TGTableTextStyleSystem
		detailLines:1
		disclosed:NO]];
	if ([TGTheme shared].wallpaper) {
		TGTableRow *reset = [TGTableRow destructiveRowWithIdentifier:@"chooser.remove"
			title:TGStr_Conversation_Theme_ResetWallpaper()
			enabled:YES
			action:^{
				[weakSelf removeChatWallpaperPressed];
			}];
		[rows addObject:reset];
	}
	return rows;
}

- (NSArray *)builtinRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	NSArray *names = TGWallpaperBuiltinNames();
	CGSize swatch = CGSizeMake(30, 30);
	for (NSUInteger index = 0; index < names.count; index++) {
		NSString *file = TGWallpaperBuiltinFileAtIndex((NSInteger)index);
		UIImage *thumb = [UIImage imageNamed:[file stringByAppendingString:@"-thumbnail.jpg"]];
		UIImage *image = thumb
			? [self swatchFromImage:thumb size:swatch]
			: [self blankSwatchOfSize:swatch];
		NSString *identifier = [NSString stringWithFormat:@"builtin.%lu", (unsigned long)index];
		TGTableRow *row = [TGTableRow imageRowWithIdentifier:identifier
			title:names[index]
			subtitle:@""
			image:image
			action:^{
				[weakSelf applyBuiltinWallpaperAtRow:(NSInteger)index];
			}];
		row = [row checkedWhen:[[TGTheme shared].builtinWallpaperName isEqualToString:file]];
		[rows addObject:[row styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:NO]];
	}
	return rows;
}

- (NSArray *)accountRows {
	if (!self.backgrounds.count) {
		TGTableRow *status = [TGTableRow actionRowWithIdentifier:@"account.status"
			title:TGWallpaperListText(self.backgroundsLoaded, self.backgroundsFailed)
			enabled:NO
			action:nil];
		status = [[status withTitleTone:TGTableRowToneMuted] styledWithTitleStyle:TGTableTextStyleRegular15
			detailStyle:TGTableTextStyleDefault
			detailLines:1
			disclosed:NO];
		return @[ status ];
	}
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	CGSize swatch = CGSizeMake(30, 30);
	for (NSInteger index = 0; index < (NSInteger)self.backgrounds.count; index++) {
		NSDictionary *background = self.backgrounds[index];
		if (![background isKindOfClass:[NSDictionary class]])
			continue;
		NSString *backgroundId = [background[@"id"] isKindOfClass:[NSString class]] ? background[@"id"] : nil;
		UIImage *image = [self swatchForBackground:background size:swatch] ?: [self blankSwatchOfSize:swatch];
		NSString *identifier = [NSString stringWithFormat:@"account.%ld", (long)index];
		TGTableRow *row = [TGTableRow imageRowWithIdentifier:identifier
			title:TGWallpaperTitleForBackground(background, [self ordinalOfBackgroundAtRow:index])
			subtitle:TGWallpaperDetailForBackground(background)
			image:image
			action:^{
				[weakSelf applyBackground:background];
			}];
		row = [row checkedWhen:self.wallpaperBackgroundId.length > 0 && [self.wallpaperBackgroundId isEqualToString:backgroundId]];
		row = [row longPressedWith:^{
			[weakSelf pressBackground:background atRow:index];
		}];
		[rows addObject:[row styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:NO]];
	}
	return rows;
}

- (NSString *)accountFooter {
	return [TGCapabilities canShowWallpaper]
		? TGStr_Wallpaper_PhotoAllowedSectionFooter()
		: TGStr_Settings_ThisDeviceHasTooLittleMemory();
}

- (void)confirmClearBackgroundList {
	UIAlertView *confirm = [[UIAlertView alloc]
			initWithTitle:TGStr_Wallpaper_ResetWallpapers()
				  message:TGStr_Wallpaper_ResetWallpapersInfo()
				 delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:TGStr_Wallpaper_ResetWallpapersConfirmation(), nil];
	confirm.tag = 406;
	[confirm show];
}

- (void)applyBuiltinWallpaperAtRow:(NSInteger)row {
	if ((NSUInteger)row >= TGWallpaperBuiltinNames().count)
		return;
	if (![TGCapabilities canShowWallpaper]) {
		UIAlertView *alert = [UIAlertView alloc];
		alert = [alert initWithTitle:TGStr_Settings_ChatBackground()
							 message:TGStr_Settings_ThisDeviceHasTooLittleMemory()
							delegate:nil
				   cancelButtonTitle:TGStr_Common_OK()
				   otherButtonTitles:nil];
		[alert show];
		return;
	}

	NSString *file = TGWallpaperBuiltinFileAtIndex(row);
	if (![[TGTheme shared] applyBuiltinWallpaperNamed:file]) {
		self.wallpaperOriginal = nil;
		self.wallpaperBackgroundId = nil;
		UIAlertView *alert = [UIAlertView alloc];
		alert = [alert initWithTitle:TGStr_Settings_ChatBackground()
							 message:TGStr_Settings_ThatBackgroundIsMissingFromThis()
							delegate:nil
				   cancelButtonTitle:TGStr_Common_OK()
				   otherButtonTitles:nil];
		[alert show];
		return;
	}

	self.wallpaperBackgroundId = nil;
	[TGTheme shared].defaultBackgroundId = nil;
	self.wallpaperOriginal = [TGTheme shared].wallpaper;
	if (self.wallpaperBlurred)
		[self installWallpaperFromOriginal];
	[self refreshScreen];
	[self syncBuiltinWallpaperNamed:file];
}

- (void)syncBuiltinWallpaperNamed:(NSString *)name {
	NSString *path = [[NSBundle mainBundle] pathForResource:name ofType:@"jpg"];
	if (!path.length)
		return;
	[TGSettingsService setDefaultBackgroundAtPath:path
										  blurred:self.wallpaperBlurred
									 forDarkTheme:NO
									   completion:^(NSDictionary *background) {
										   if (![background isKindOfClass:[NSDictionary class]])
											   TGPrivacyComplain(TGStr_Chat_WallpaperCouldNotBeSet());
									   }];
}

- (void)removeChatWallpaperPressed {
	self.wallpaperOriginal = nil;
	self.wallpaperBackgroundId = nil;
	[TGTheme shared].defaultBackgroundId = nil;
	[[TGTheme shared] setWallpaperImage:nil];
	[TGSettingsService resetDefaultBackgroundForDarkTheme:NO completion:^(BOOL success) {
		if (!success)
			TGPrivacyComplain(TGStr_Privacy_TheSettingCouldNotBeChanged());
	}];
	[self refreshScreen];
}

- (void)showWallpaperColourSheet {
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:TGStr_Wallpaper_SetColor()
					  delegate:self
				   otherTitles:[TGWallpaperViewController wallpaperColourNames]
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 150;
	[self showSheet:sheet forRowWithIdentifier:@"chooser.colour"];
}

- (void)pushWallpaperGradientScreen {
	NSInteger topColor = [[TGWallpaperViewController wallpaperGradientValues].firstObject[0] integerValue];
	NSInteger bottomColor = [[TGWallpaperViewController wallpaperGradientValues].firstObject[1] integerValue];
	NSInteger rotation = 45;

	for (NSDictionary *background in self.backgrounds) {
		if (![background isKindOfClass:[NSDictionary class]] || ![background[@"isDefault"] boolValue])
			continue;
		NSNumber *top = background[@"topColor"];
		NSNumber *bottom = background[@"bottomColor"];
		if (![top isKindOfClass:[NSNumber class]] || ![bottom isKindOfClass:[NSNumber class]])
			continue;
		if ([top integerValue] == [bottom integerValue])
			continue;
		topColor = [top integerValue];
		bottomColor = [bottom integerValue];
		NSNumber *rot = background[@"rotation"];
		if ([rot isKindOfClass:[NSNumber class]])
			rotation = [rot integerValue];
		break;
	}

	TGWallpaperGradientViewController *screen = [[TGWallpaperGradientViewController alloc] init];
	screen.topColor = topColor;
	screen.bottomColor = bottomColor;
	screen.rotation = rotation;
	__weak typeof(self) weakSelf = self;
	screen.onApplied = ^(NSDictionary *background) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || ![background isKindOfClass:[NSDictionary class]])
			return;
		strongSelf.wallpaperOriginal = nil;
		[strongSelf adoptBackgroundLocally:background];
	};
	[self.navigationController pushViewController:screen animated:YES];
}

- (void)applyBackground:(NSDictionary *)background {
	BOOL isPhoto = [background[@"fileId"] isKindOfClass:[NSNumber class]] && ![TGWallpaperKindOfBackground(background) isEqualToString:@"pattern"];
	if (isPhoto && ![TGCapabilities canShowWallpaper]) {
		UIAlertView *alert = [UIAlertView alloc];
		alert = [alert initWithTitle:TGStr_Settings_ChatBackground()
							 message:TGStr_Settings_ThisDeviceHasTooLittleMemory()
							delegate:nil
				   cancelButtonTitle:TGStr_Common_OK()
				   otherButtonTitles:nil];
		[alert show];
		return;
	}

	__weak typeof(self) weakSelf = self;
	[TGSettingsService setDefaultBackgroundRow:background
									   blurred:(isPhoto && self.wallpaperBlurred)
								  forDarkTheme:NO
									completion:^(NSDictionary *applied) {
										if (!applied) {
											TGPrivacyComplain(TGStr_Chat_WallpaperCouldNotBeSet());
											return;
										}
										[weakSelf adoptBackgroundLocally:applied];
									}];
}

- (void)adoptBackgroundLocally:(NSDictionary *)background {
	NSNumber *fileId = background[@"fileId"];
	NSString *kind = TGWallpaperKindOfBackground(background);
	BOOL isPhoto = [kind isEqualToString:@"wallpaper"];
	BOOL isPattern = [kind isEqualToString:@"pattern"];
	if ((isPhoto || isPattern) && [fileId isKindOfClass:[NSNumber class]] && [TGCapabilities canShowWallpaper]) {
		if (isPhoto) {
			self.wallpaperBackgroundId = [background[@"id"] isKindOfClass:[NSString class]]
				? background[@"id"]
				: nil;
			self.wallpaperBackgroundIsMoving = [background[@"isMoving"] boolValue];
		} else {
			self.wallpaperBackgroundId = nil;
		}
		[TGTheme shared].defaultBackgroundId = self.wallpaperBackgroundId;
		__weak typeof(self) weakSelf = self;
		[TGFileDownloadService downloadFile:fileId.longLongValue
								 completion:^(NSString *path) {
									 if (!path.length) {
										 [weakSelf refreshScreen];
										 return;
									 }
									 CGSize screenPoints = [UIScreen mainScreen].bounds.size;
									 CGFloat screenScale = [UIScreen mainScreen].scale;
									 if (screenScale < 1.0f)
										 screenScale = 1.0f;
									 CGFloat wallpaperPixels =
										 MAX(screenPoints.width, screenPoints.height) * screenScale;
									 dispatch_async(TGImageDecodeQueue(), ^{
										 UIImage *image = nil;
										 @autoreleasepool {
											 image = TGDecodeThumbnail(path, wallpaperPixels);
											 if (image && isPattern)
												 image = [weakSelf compositePatternImage:image
														   overBackground:background
																	 size:image.size];
										 }
										 dispatch_async(dispatch_get_main_queue(), ^{
											 if (image) {
												 weakSelf.wallpaperOriginal = [weakSelf wallpaperSizedImage:image];
												 [weakSelf installWallpaperFromOriginal];
											 }
											 [weakSelf refreshScreen];
										 });
									 });
								 }];
		return;
	}

	self.wallpaperBackgroundId = nil;
	[TGTheme shared].defaultBackgroundId = nil;
	CGSize screen = [UIScreen mainScreen].bounds.size;
	UIImage *fill = [self swatchForBackground:background size:screen];
	if (fill)
		[[TGTheme shared] setWallpaperImage:fill];
	[self refreshScreen];
}

- (void)actionSheet:(UIActionSheet *)sheet clickedButtonAtIndex:(NSInteger)index {
	if (index == sheet.cancelButtonIndex)
		return;

	if (sheet.tag == 150) {
		[self applyWallpaperFillAtIndex:index];
		return;
	}

	if (sheet.tag == 152)
		[self handlePressedBackgroundSheet:sheet atIndex:index];
}

- (void)applyWallpaperFillAtIndex:(NSInteger)index {
	NSArray *values = [TGWallpaperViewController wallpaperColourValues];
	if ((NSUInteger)index >= values.count)
		return;
	__weak typeof(self) weakSelf = self;
	[TGSettingsService setDefaultBackgroundColor:[values[index] integerValue]
									 forDarkTheme:NO
									   completion:^(NSDictionary *background) {
										   if (![background isKindOfClass:[NSDictionary class]]) {
											   TGPrivacyComplain(TGStr_Chat_WallpaperCouldNotBeSet());
											   return;
										   }
										   weakSelf.wallpaperOriginal = nil;
										   [weakSelf adoptBackgroundLocally:background];
									   }];
}

- (void)pressBackground:(NSDictionary *)background atRow:(NSInteger)row {
	self.pressedBackground = background;
	NSInteger cancelIndex;
	NSString *sheetTitle = TGWallpaperTitleForBackground(background, [self ordinalOfBackgroundAtRow:row]);
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:sheetTitle
					  delegate:self
				   otherTitles:@[ TGStr_GroupInfo_InviteLink_CopyLink(),
					   TGStr_Wallpaper_DeleteConfirmation(1) ]
			  destructiveIndex:1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 152;
	[self showSheet:sheet forRowWithIdentifier:[NSString stringWithFormat:@"account.%ld", (long)row]];
}

- (void)handlePressedBackgroundSheet:(UIActionSheet *)sheet atIndex:(NSInteger)index {
	NSDictionary *background = self.pressedBackground;
	if (![background isKindOfClass:[NSDictionary class]])
		return;
	if (index == sheet.destructiveButtonIndex) {
		NSString *backgroundId = [background[@"id"] isKindOfClass:[NSString class]]
			? background[@"id"]
			: nil;
		if (!backgroundId)
			return;
		__weak typeof(self) weakSelf = self;
		[TGSettingsService removeInstalledBackgroundId:backgroundId completion:^(BOOL success) {
			typeof(self) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (!success) {
				TGPrivacyComplain(TGStr_Privacy_TheSettingCouldNotBeChanged());
				return;
			}
			NSMutableArray *rest = [strongSelf.backgrounds mutableCopy];
			[rest removeObject:background];
			strongSelf.backgrounds = rest;
			if ([strongSelf.wallpaperBackgroundId isEqualToString:backgroundId]) {
				strongSelf.wallpaperBackgroundId = nil;
				strongSelf.wallpaperOriginal = nil;
				[TGTheme shared].defaultBackgroundId = nil;
				[[TGTheme shared] setWallpaperImage:nil];
			}
			[strongSelf refreshScreen];
		}];
		return;
	}
	NSString *name = [background[@"name"] isKindOfClass:[NSString class]]
		? background[@"name"]
		: nil;
	NSString *kind = [background[@"kind"] isKindOfClass:[NSString class]]
		? background[@"kind"]
		: @"wallpaper";
	if (!name.length)
		return;
	[TGSettingsService shareUrlForBackgroundNamed:name kind:kind
									   completion:^(NSString *url) {
										   if (!url.length)
											   return;
										   [UIPasteboard generalPasteboard].string = url;
										   UIAlertView *copied = [UIAlertView alloc];
										   copied = [copied initWithTitle:TGStr_Conversation_LinkCopied()
																  message:url
																 delegate:nil
														cancelButtonTitle:TGStr_Common_OK()
														otherButtonTitles:nil];
										   [copied show];
									   }];
}

- (void)presentWallpaperPicker {
	if (![UIImagePickerController isSourceTypeAvailable:
				UIImagePickerControllerSourceTypePhotoLibrary]) {
		UIAlertView *alert = [UIAlertView alloc];
		alert = [alert initWithTitle:TGStr_Settings_ChatBackground()
							 message:TGStr_Chat_ThereIsNoPhotoLibraryOn()
							delegate:nil
				   cancelButtonTitle:TGStr_Common_OK()
				   otherButtonTitles:nil];
		[alert show];
		return;
	}
	UIImagePickerController *picker = [[UIImagePickerController alloc] init];
	picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
	picker.delegate = self;
	[self showPicker:picker];
}

- (void)showPicker:(UIImagePickerController *)picker {
	if (UI_USER_INTERFACE_IDIOM() != UIUserInterfaceIdiomPad) {
		[self presentViewController:picker animated:YES completion:nil];
		return;
	}
	[self dismissPickerPopover];
	UIPopoverController *popover =
		[[UIPopoverController alloc] initWithContentViewController:picker];
	self.pickerPopover = popover;
	[popover presentPopoverFromRect:[self rectForRowWithIdentifier:@"chooser.custom"]
							 inView:self.tableView
		   permittedArrowDirections:UIPopoverArrowDirectionAny
						   animated:YES];
}

- (BOOL)dismissPickerPopover {
	if (!self.pickerPopover)
		return NO;
	[self.pickerPopover dismissPopoverAnimated:YES];
	self.pickerPopover = nil;
	return YES;
}

- (void)showSheet:(UIActionSheet *)sheet forRowWithIdentifier:(NSString *)identifier {
	CGRect rect = [self rectForRowWithIdentifier:identifier];
	if (UI_USER_INTERFACE_IDIOM() != UIUserInterfaceIdiomPad) {
		[sheet tg_showFromRect:rect inView:self.tableView];
		return;
	}
	[sheet showFromRect:rect inView:self.tableView animated:YES];
}

- (void)imagePickerController:(UIImagePickerController *)picker
	didFinishPickingMediaWithInfo:(NSDictionary *)info {
	if (![self dismissPickerPopover])
		[picker dismissViewControllerAnimated:YES completion:nil];
	UIImage *image = info[UIImagePickerControllerOriginalImage];
	if (image) {
		self.wallpaperBackgroundId = nil;
		[TGTheme shared].defaultBackgroundId = nil;
		self.wallpaperOriginal = [self wallpaperSizedImage:image];
		[self installWallpaperFromOriginal];
		[self uploadWallpaperFromOriginal];
	}
	[self refreshScreen];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
	if (![self dismissPickerPopover])
		[picker dismissViewControllerAnimated:YES completion:nil];
}

- (void)uploadWallpaperFromOriginal {
	if (!self.wallpaperOriginal)
		return;
	NSData *jpeg = UIImageJPEGRepresentation(self.wallpaperOriginal, 0.8f);
	NSString *path = [NSTemporaryDirectory()
		stringByAppendingPathComponent:@"tg-wallpaper.jpg"];
	if (!jpeg || ![jpeg writeToFile:path atomically:YES]) {
		TGPrivacyComplain(TGStr_Settings_ThePictureIsInPlaceOn());
		return;
	}

	__weak typeof(self) weakSelf = self;
	[TGSettingsService setDefaultBackgroundAtPath:path
										  blurred:self.wallpaperBlurred
									 forDarkTheme:NO
									   completion:^(NSDictionary *background) {
										   [[NSFileManager defaultManager] removeItemAtPath:path error:NULL];
										   __strong typeof(weakSelf) strongSelf = weakSelf;
										   if (!strongSelf)
											   return;
										   if (![background isKindOfClass:[NSDictionary class]]) {
											   strongSelf.wallpaperBackgroundId = nil;
											   [TGTheme shared].defaultBackgroundId = nil;
											   TGPrivacyComplain(TGStr_Chat_WallpaperCouldNotBeSet());
											   return;
										   }
										   strongSelf.wallpaperBackgroundId = [background[@"id"] isKindOfClass:[NSString class]]
											   ? background[@"id"]
											   : nil;
										   [TGTheme shared].defaultBackgroundId = strongSelf.wallpaperBackgroundId;
										   strongSelf.wallpaperBackgroundIsMoving = [background[@"isMoving"] boolValue];
										   [strongSelf loadWallpaperPage];
									   }];
}

- (void)installWallpaperFromOriginal {
	if (!self.wallpaperOriginal)
		return;

	NSString *builtin = [TGTheme shared].builtinWallpaperName;
	[[TGTheme shared] setWallpaperImage:self.wallpaperBlurred
			? TGBoxBlurredImage(self.wallpaperOriginal)
			: self.wallpaperOriginal];
	[TGTheme shared].builtinWallpaperName = builtin;
}

- (void)changeWallpaperBlurred:(BOOL)blurred {
	self.wallpaperBlurred = blurred;
	[[NSUserDefaults standardUserDefaults] setBool:blurred
											forKey:TGSettingsWallpaperBlurKey];
	[[NSUserDefaults standardUserDefaults] synchronize];
	[self installWallpaperFromOriginal];
	if (!self.wallpaperBackgroundId.length)
		return;
	[TGSettingsService setDefaultBackgroundId:self.wallpaperBackgroundId
									  blurred:blurred
									   moving:self.wallpaperBackgroundIsMoving
								 forDarkTheme:NO
								   completion:nil];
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

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (buttonIndex == alertView.cancelButtonIndex)
		return;
	if (alertView.tag == 406)
		[self confirmedResetInstalledBackgrounds];
}

- (void)confirmedResetInstalledBackgrounds {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService resetInstalledBackgroundsWithCompletion:^(BOOL success) {
		if (!success) {
			TGPrivacyComplain(TGStr_Privacy_TheSettingCouldNotBeChanged());
			return;
		}
		[weakSelf loadWallpaperPage];
	}];
}

- (UIImage *)swatchForBackground:(NSDictionary *)background size:(CGSize)size {
	NSNumber *top = background[@"topColor"];
	NSNumber *bottom = background[@"bottomColor"];
	if (![top isKindOfClass:[NSNumber class]])
		return nil;
	UIColor *topColour = TGColourFromHex((unsigned int)[top unsignedIntValue]);
	UIColor *bottomColour = [bottom isKindOfClass:[NSNumber class]]
		? TGColourFromHex((unsigned int)[bottom unsignedIntValue])
		: topColour;
	CGFloat rotation = [background[@"rotation"] isKindOfClass:[NSNumber class]]
		? [background[@"rotation"] floatValue]
		: 0.0f;

	UIGraphicsBeginImageContextWithOptions(size, YES, 1.0f);
	CGContextRef context = UIGraphicsGetCurrentContext();
	if (!context) {
		UIGraphicsEndImageContext();
		return nil;
	}
	CGFloat locations[2] = {0.0f, 1.0f};
	NSArray *colours = @[ (id)topColour.CGColor, (id)bottomColour.CGColor ];
	CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
	CGGradientRef gradient = CGGradientCreateWithColors(space,
		(__bridge CFArrayRef)colours, locations);
	if (gradient) {
		CGPoint startPoint, endPoint;
		TGWallpaperGradientPoints(rotation, size, &startPoint, &endPoint);
		CGContextDrawLinearGradient(context, gradient, startPoint, endPoint, 0);
		CGGradientRelease(gradient);
	} else {
		CGContextSetFillColorWithColor(context, topColour.CGColor);
		CGContextFillRect(context, CGRectMake(0, 0, size.width, size.height));
	}
	CGColorSpaceRelease(space);
	UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
	UIGraphicsEndImageContext();
	return image;
}

- (UIImage *)compositePatternImage:(UIImage *)pattern
					overBackground:(NSDictionary *)background
							  size:(CGSize)size {
	UIImage *fill = [self swatchForBackground:background size:size];
	if (!pattern)
		return fill;
	if (!fill) {
		UIGraphicsBeginImageContextWithOptions(size, YES, 1.0f);
		CGContextRef context = UIGraphicsGetCurrentContext();
		if (context) {
			CGContextSetFillColorWithColor(context, [UIColor blackColor].CGColor);
			CGContextFillRect(context, CGRectMake(0, 0, size.width, size.height));
			fill = UIGraphicsGetImageFromCurrentImageContext();
		}
		UIGraphicsEndImageContext();
	}

	NSInteger intensity = [background[@"intensity"] isKindOfClass:[NSNumber class]]
		? [background[@"intensity"] integerValue]
		: 50;
	BOOL inverted = [background[@"isInverted"] boolValue];
	return TGCompositeWallpaperPattern(fill, pattern, intensity, inverted) ?: fill;
}

- (UIImage *)swatchFromImage:(UIImage *)image size:(CGSize)size {
	if (!image)
		return nil;
	UIGraphicsBeginImageContextWithOptions(size, YES, 0.0f);
	CGFloat scale = MAX(size.width / image.size.width,
		size.height / image.size.height);
	CGSize drawn = CGSizeMake(image.size.width * scale, image.size.height * scale);
	[image drawInRect:CGRectMake((size.width - drawn.width) / 2.0f,
						  (size.height - drawn.height) / 2.0f, drawn.width, drawn.height)];
	UIImage *result = UIGraphicsGetImageFromCurrentImageContext();
	UIGraphicsEndImageContext();
	return result;
}

- (NSInteger)ordinalOfBackgroundAtRow:(NSInteger)row {
	if ((NSUInteger)row >= self.backgrounds.count)
		return 0;
	NSString *kind = TGWallpaperKindOfBackground(self.backgrounds[row]);
	NSInteger ordinal = 0;
	for (NSInteger index = 0; index < row; index++)
		if ([TGWallpaperKindOfBackground(self.backgrounds[index]) isEqualToString:kind])
			ordinal++;
	return ordinal;
}

- (UIImage *)blankSwatchOfSize:(CGSize)size {
	static UIImage *cached = nil;
	if (cached && CGSizeEqualToSize(cached.size, size))
		return cached;
	UIGraphicsBeginImageContextWithOptions(size, YES, 1.0f);
	CGContextRef context = UIGraphicsGetCurrentContext();
	if (!context) {
		UIGraphicsEndImageContext();
		return nil;
	}
	CGContextSetFillColorWithColor(context, TGColourFromHex(0xd6dae0).CGColor);
	CGContextFillRect(context, CGRectMake(0, 0, size.width, size.height));
	CGContextSetStrokeColorWithColor(context, TGColourFromHex(0xb0b6be).CGColor);
	CGContextStrokeRect(context, CGRectMake(0.5f, 0.5f, size.width - 1, size.height - 1));
	UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
	UIGraphicsEndImageContext();
	cached = image;
	return image;
}

@end
