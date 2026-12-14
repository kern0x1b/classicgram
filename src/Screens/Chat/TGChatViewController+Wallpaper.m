#import "TGChatViewController.h"
#import "TGChatViewControllerInternal.h"
#import "TGNotificationCatalog.h"
#import "TGChatService.h"
#import "TDError.h"
#import "TDLib.h"
#import "TGAppSettingsBackground.h"
#import "TGTheme.h"
#import "TGCapabilities.h"
#import "TGFileDownloadService.h"
#import "TGImageDecode.h"
#import "TGAlertView.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGHexColour.h"
#import "TGImageRender.h"

@implementation TGChatViewController (Wallpaper)

- (void)loadChatWallpaper {
	self.chatBackgroundId = nil;
	self.wallpaperView.image = [TGCapabilities canShowWallpaper] ? [[TGTheme shared] wallpaper] : nil;

	if (!self.chatId)
		return;

	NSUInteger generation = ++self.chatWallpaperLoadGeneration;
	__weak typeof(self) weakSelf = self;
	[TGChatService chatWithChatId:self.chatId
					   completion:^(TDChat *chat, TDError *error) {
						   __strong typeof(weakSelf) strongSelf = weakSelf;
						   if (!strongSelf || strongSelf.chatWallpaperLoadGeneration != generation)
							   return;
						   if (error)
							   return;
						   [strongSelf applyChatWallpaperRow:chat.background.background generation:generation];
					   }];
}

- (void)applyChatWallpaperRow:(TDBackground *)row generation:(NSUInteger)generation {
	self.chatBackgroundId = row ? TGASBackgroundIdentifier(row) : nil;

	if (!row) {
		self.wallpaperView.image = [TGCapabilities canShowWallpaper] ? [[TGTheme shared] wallpaper] : nil;
		return;
	}

	TDFile *file = row.document.document;
	TDBackgroundTypeKind kind = row.type.kind;
	BOOL isPattern = kind == TDBackgroundTypeKindBackgroundTypePattern;
	BOOL isPhoto = file != nil && !isPattern && kind != TDBackgroundTypeKindBackgroundTypeFill;

	if (isPhoto) {
		if (![TGCapabilities canShowWallpaper]) {
			self.wallpaperView.image = nil;
			return;
		}
		[self downloadChatWallpaperFile:file.identifier
								blurred:TGASIsBlurred(row)
							 generation:generation];
		return;
	}

	CGSize size = self.wallpaperView.bounds.size;
	if (size.width < 1 || size.height < 1)
		size = self.view.bounds.size;
	UIImage *swatch = [self chatWallpaperSwatchForRow:row size:size];
	if (swatch)
		self.wallpaperView.image = swatch;

	if (isPattern && file && swatch && [TGCapabilities canShowWallpaper])
		[self downloadChatWallpaperPattern:file.identifier overFill:swatch row:row generation:generation];
}

- (void)downloadChatWallpaperFile:(long long)fileId
						  blurred:(BOOL)blurred
					   generation:(NSUInteger)generation {
	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService downloadFile:fileId completion:^(NSString *path) {
		if (!path.length)
			return;
		CGSize screenPoints = [UIScreen mainScreen].bounds.size;
		CGFloat screenScale = [UIScreen mainScreen].scale;
		if (screenScale < 1.0f)
			screenScale = 1.0f;
		CGFloat wallpaperPixels = MAX(screenPoints.width, screenPoints.height) * screenScale;
		dispatch_async(TGImageDecodeQueue(), ^{
			UIImage *image = nil;
			@autoreleasepool {
				image = TGDecodeThumbnail(path, wallpaperPixels);
				if (image && blurred)
					image = TGBoxBlurredImage(image);
			}
			dispatch_async(dispatch_get_main_queue(), ^{
				__strong typeof(weakSelf) strongSelf = weakSelf;
				if (!strongSelf || strongSelf.chatWallpaperLoadGeneration != generation || !image)
					return;
				strongSelf.wallpaperView.image = image;
			});
		});
	}];
}

- (void)downloadChatWallpaperPattern:(long long)fileId
							overFill:(UIImage *)fill
								 row:(TDBackground *)row
						  generation:(NSUInteger)generation {
	TDBackgroundTypePattern *pattern = (TDBackgroundTypePattern *)row.type;
	NSInteger intensity = pattern.intensity;
	BOOL isInverted = pattern.isInverted;
	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService downloadFile:fileId completion:^(NSString *path) {
		if (!path.length)
			return;
		CGSize screenPoints = [UIScreen mainScreen].bounds.size;
		CGFloat screenScale = [UIScreen mainScreen].scale;
		if (screenScale < 1.0f)
			screenScale = 1.0f;
		CGFloat wallpaperPixels = MAX(screenPoints.width, screenPoints.height) * screenScale;
		dispatch_async(TGImageDecodeQueue(), ^{
			UIImage *composited = nil;
			@autoreleasepool {
				UIImage *pattern = TGDecodeThumbnail(path, wallpaperPixels);
				if (pattern)
					composited = TGCompositeWallpaperPattern(fill, pattern, intensity, isInverted);
			}
			dispatch_async(dispatch_get_main_queue(), ^{
				__strong typeof(weakSelf) strongSelf = weakSelf;
				if (!strongSelf || strongSelf.chatWallpaperLoadGeneration != generation || !composited)
					return;
				strongSelf.wallpaperView.image = composited;
			});
		});
	}];
}

- (UIImage *)chatWallpaperSwatchForRow:(TDBackground *)row size:(CGSize)size {
	int32_t top = 0;
	int32_t bottom = 0;
	NSInteger rotationValue = 0;
	if (!TGASFillEnds(TGASBackgroundFill(row), &top, &bottom, &rotationValue))
		return nil;
	UIColor *topColour = TGColourFromHex((unsigned int)top);
	UIColor *bottomColour = TGColourFromHex((unsigned int)bottom);
	CGFloat rotation = rotationValue;

	UIImage *image = TGRenderImage(size, YES, 1.0f, ^{
		CGContextRef context = UIGraphicsGetCurrentContext();
		CGFloat locations[2] = {0.0f, 1.0f};
		NSArray *colours = @[ (id)topColour.CGColor, (id)bottomColour.CGColor ];
		CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
		CGGradientRef gradient = CGGradientCreateWithColors(space, (__bridge CFArrayRef)colours, locations);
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
	});
	return image;
}

- (void)chatBackgroundChanged:(TGChatBackgroundDidChangePayload *)payload {
	if (payload.chatId && payload.chatId.longLongValue != self.chatId)
		return;
	[self loadChatWallpaper];
}

- (void)offerWallpaperRevertForMessage:(TGMessagePresentation *)m {
	if (![self wallpaperRevertTargetFor:m])
		return;
	__weak typeof(self) weakSelf = self;
	__block __weak TGAlertView *weakAlert = nil;
	TGAlertView *ask = [[TGAlertView alloc] initWithTitle:TGStr_Chat_WallpaperChangedAlertTitle()
												  message:TGStr_Chat_WallpaperChangedAlertMessage()
										cancelButtonTitle:TGStr_Chat_WallpaperChangedKeep()
											okButtonTitle:TGStr_Chat_WallpaperChangedRevert()
										  completionBlock:^(bool okButtonPressed) {
											  [weakSelf handleWallpaperRevertAlert:weakAlert okButtonPressed:okButtonPressed];
										  }];
	weakAlert = ask;
	[ask show];
}

- (void)handleWallpaperRevertAlert:(TGAlertView *)alertView okButtonPressed:(bool)okButtonPressed {
	if (!okButtonPressed)
		return;
	int64_t chatId = self.chatId;
	__weak typeof(self) weakSelf = self;
	[TGChatService deleteChatBackgroundWithChatId:chatId
								  restorePrevious:YES
									   completion:^(__unused TDOk *ok, TDError *error) {
											TGChatViewController *strongSelf = weakSelf;
											if (!strongSelf)
												return;
											if (error) {
												TGAlertView *complaint = [TGAlertView alloc];
												complaint = [complaint initWithTitle:nil
																			 message:TGStr_Chat_WallpaperCouldNotBeReverted()
																			delegate:nil
																   cancelButtonTitle:TGStr_Common_OK()
																   otherButtonTitles:nil];
												[complaint show];
												return;
											}
											[strongSelf loadChatWallpaper];
										}];
}

@end
