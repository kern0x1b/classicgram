#import "TGActionSheet.h"
#import "TGWallpaperViewController.h"
#import "TGWallpaperGradientViewController.h"
#import "TGWallpaperGradientListBridge.h"
#import "TGWallpaperGradientModels.h"
#import "TGWallpaperGradientHeaderCell.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGSettingsService.h"
#import "TGActionSheetIndexBuilder.h"
#import "TDError.h"

static const NSInteger kWallpaperGradientTopSheetTag = 8301;
static const NSInteger kWallpaperGradientBottomSheetTag = 8302;

@interface TGWallpaperGradientViewController () <UIActionSheetDelegate, TGWallpaperGradientListHandler, TGWallpaperGradientHeaderDelegate>
@property (nonatomic, strong) TGWallpaperGradientListBridge *list;
@property (nonatomic, assign) BOOL applyingGradient;
@end

@implementation TGWallpaperGradientViewController

- (instancetype)init {
	TGWallpaperGradientListBridge *list = [[TGWallpaperGradientListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		_list = list;
		list.handler = self;
	}
	return self;
}

- (void)loadModelsWithCompletion:(void (^)(TGWallpaperGradientModels *container, NSError *error))completion {
	NSArray *names = [TGWallpaperViewController wallpaperGradientNames];
	NSArray *values = [TGWallpaperViewController wallpaperGradientValues];
	NSUInteger count = MIN(names.count, values.count);
	NSMutableArray *models = [NSMutableArray arrayWithCapacity:count];
	for (NSUInteger index = 0; index < count; index++) {
		NSArray *pair = values[index];
		[models addObject:@{
			@"identifier": [NSString stringWithFormat:@"preset.%lu", (unsigned long)index],
			@"title": names[index],
			@"topColor": pair[0],
			@"bottomColor": pair[1],
		}];
	}
	TGWallpaperGradientModels *container = [[TGWallpaperGradientModels alloc] init];
	container.models = models;
	completion(container, nil);
}

- (BOOL)isSelectedModel:(NSDictionary *)model {
	return [model[@"topColor"] integerValue] == self.topColor && [model[@"bottomColor"] integerValue] == self.bottomColor;
}

- (void)selectModel:(NSDictionary *)model {
	[self selectPresetTop:[model[@"topColor"] integerValue] bottom:[model[@"bottomColor"] integerValue]];
}

- (void)wallpaperGradientHeaderDidTapPreview {
	[self previewTapped];
}

- (void)wallpaperGradientHeaderDidTapSwatchForTop:(BOOL)isTop fromView:(UIView *)view {
	[self presentColourSheetForTop:isTop fromView:view];
}

- (void)previewTapped {
	if (self.applyingGradient)
		return;
	self.rotation = (self.rotation + 45) % 360;
	[self refreshScreen];
	[self persist];
}

- (void)presentColourSheetForTop:(BOOL)isTop fromView:(UIView *)view {
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:TGStr_Wallpaper_SetColor()
					  delegate:self
				   otherTitles:[TGWallpaperViewController wallpaperColourNames]
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = isTop ? kWallpaperGradientTopSheetTag : kWallpaperGradientBottomSheetTag;
	[sheet tg_showFromRect:view.frame inView:view.superview];
}

- (void)actionSheet:(UIActionSheet *)actionSheet clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (buttonIndex == actionSheet.cancelButtonIndex)
		return;
	if (actionSheet.tag != kWallpaperGradientTopSheetTag
		&& actionSheet.tag != kWallpaperGradientBottomSheetTag)
		return;
	if (self.applyingGradient)
		return;

	NSArray *values = [TGWallpaperViewController wallpaperColourValues];
	if ((NSUInteger)buttonIndex >= values.count)
		return;
	NSInteger colour = [values[buttonIndex] integerValue];
	if (actionSheet.tag == kWallpaperGradientTopSheetTag)
		self.topColor = colour;
	else
		self.bottomColor = colour;

	[self refreshScreen];
	[self persist];
}

- (void)persist {
	self.applyingGradient = YES;
	__weak typeof(self) weakSelf = self;
	[TGSettingsService setDefaultBackgroundGradientTop:self.topColor
												bottom:self.bottomColor
											  rotation:self.rotation
										  forDarkTheme:NO
											completion:^(TDBackground *background, TDError *error) {
												__strong typeof(weakSelf) strongSelf = weakSelf;
												if (!strongSelf)
													return;
												strongSelf.applyingGradient = NO;
												if (error)
													return;
												if (strongSelf.onApplied)
													strongSelf.onApplied(background);
											}];
}

- (void)selectPresetTop:(NSInteger)top bottom:(NSInteger)bottom {
	if (self.applyingGradient)
		return;
	self.topColor = top;
	self.bottomColor = bottom;
	self.rotation = 45;
	[self refreshScreen];
	[self persist];
}

@end
