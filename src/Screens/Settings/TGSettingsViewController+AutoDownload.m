#import "TGGroupedCaption.h"
#import "TGWallpaperListText.h"
#import "TGImageDecode.h"
#import "TGAccountUsernamesViewController.h"
#import "TGAccountSettingsViewController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGNotificationManager.h"
#import "TGSettingsViewController.h"
#import "TGEmoji.h"
#import "RootViewController.h"
#import "TGTheme.h"
#import "TGSessionsViewController.h"
#import "TGDeviceViewController.h"
#import "TGWebBrowserSettingsViewController.h"
#import "TGDevice.h"
#import "TGProxyViewController.h"
#import "TGPrivacyViewController.h"
#import "TGPrivacyViewController.h"
#import "TGTabBar.h"
#import "TGSettingsService.h"
#import "TGSnackbar.h"
#import "TGPreferenceFlags.h"
#import "TGCapabilities.h"
#import "TGAccountManager.h"
#import "TGPhoneFormat.h"
#import "TGIcons.h"
#import <QuartzCore/QuartzCore.h>
#import "TGSettingsViewControllerInternal.h"
#import "TGAutoDownloadPresets.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGWallpaperRowText.h"
#import "TGHexColour.h"

@implementation TGSettingsViewController (AutoDownload)

#pragma mark - account switch

+ (void)resetDataSaverCacheForAccountSwitch {
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	[defaults removeObjectForKey:@"TGDataSaver"];
	[defaults removeObjectForKey:TGSettingsSavedPresetsKey];
	[defaults removeObjectForKey:TGSettingsSavedCustomSettingsKey];
	[defaults removeObjectForKey:TGSettingsLessCallDataKey];
	[defaults removeObjectForKey:TGSettingsWallpaperBlurKey];
	[defaults synchronize];
}

+ (NSString *)kindOfBackground:(NSDictionary *)background {
	return TGWallpaperKindOfBackground(background);
}

+ (NSString *)colourWord:(NSDictionary *)background {
	return TGWallpaperColourWord(background);
}

+ (NSString *)titleForBackground:(NSDictionary *)background at:(NSInteger)index {
	return TGWallpaperTitleForBackground(background, index);
}

+ (NSString *)detailForBackground:(NSDictionary *)background {
	return TGWallpaperDetailForBackground(background);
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

+ (NSArray *)builtinWallpaperNames {
	return @[ TGStr_WallpaperPreview_Pattern(),
		TGStr_Wallpaper_BuiltinBoards(),
		TGStr_Wallpaper_BuiltinUmbrella(),
		TGStr_Wallpaper_BuiltinSkyline(),
		TGStr_Wallpaper_BuiltinMountains() ];
}

+ (NSString *)builtinWallpaperFileAtIndex:(NSInteger)index {
	return [NSString stringWithFormat:@"builtin-wallpaper-%d", (int)index];
}

- (UITableViewCell *)fillWallpaperCell:(UITableViewCell *)cell at:(NSIndexPath *)path {
	cell.textLabel.font = [UIFont boldSystemFontOfSize:17];

	if (path.section == 3) {
		[TGIcons actionButtonInCell:cell
							  title:TGStr_Wallpaper_ResetWallpapers()
							   kind:TGActionButtonKindDestructive
							 target:self
							 action:@selector(confirmClearBackgroundList)];
		return cell;
	}

	if (path.section == 0)
		return [self fillWallpaperChooserCell:cell at:path];

	if (path.section == 1)
		return [self fillBuiltinWallpaperCell:cell at:path];

	if (!self.backgrounds.count) {
		cell.textLabel.text = TGWallpaperListText(self.backgroundsLoaded, self.backgroundsFailed);
		cell.textLabel.font = [UIFont systemFontOfSize:15];
		cell.textLabel.textColor = [[TGTheme shared] secondaryTextColour];
		cell.selectionStyle = UITableViewCellSelectionStyleNone;
		return cell;
	}

	NSDictionary *background = self.backgrounds[path.row];
	if (![background isKindOfClass:[NSDictionary class]])
		return cell;
	cell.textLabel.text = [TGSettingsViewController
		titleForBackground:background
						at:[self ordinalOfBackgroundAtRow:path.row]];
	cell.detailTextLabel.text = [TGSettingsViewController detailForBackground:background];
	cell.detailTextLabel.textColor = [[TGTheme shared] secondaryTextColour];
	CGSize swatch = CGSizeMake(30, 30);
	cell.imageView.image = [self swatchForBackground:background size:swatch]
		?: [self blankSwatchOfSize:swatch];
	NSString *backgroundId = [background[@"id"] isKindOfClass:[NSString class]] ? background[@"id"] : nil;
	[self markChecked:self.wallpaperBackgroundId.length > 0 && [self.wallpaperBackgroundId isEqualToString:backgroundId]
					on:cell];
	return cell;
}

- (UITableViewCell *)fillBuiltinWallpaperCell:(UITableViewCell *)cell
										   at:(NSIndexPath *)path {
	NSArray *names = [TGSettingsViewController builtinWallpaperNames];
	if ((NSUInteger)path.row >= names.count)
		return cell;
	cell.textLabel.text = names[path.row];

	NSString *file = [TGSettingsViewController builtinWallpaperFileAtIndex:path.row];
	CGSize swatch = CGSizeMake(30, 30);
	UIImage *thumb = [UIImage imageNamed:
			[file stringByAppendingString:@"-thumbnail.jpg"]];
	cell.imageView.image = thumb
		? [self swatchFromImage:thumb size:swatch]
		: [self blankSwatchOfSize:swatch];

	[self markChecked:[[TGTheme shared].builtinWallpaperName isEqualToString:file]
				   on:cell];
	return cell;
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
	NSString *kind = [TGSettingsViewController kindOfBackground:self.backgrounds[row]];
	NSInteger ordinal = 0;
	for (NSInteger index = 0; index < row; index++)
		if ([[TGSettingsViewController kindOfBackground:self.backgrounds[index]]
				isEqualToString:kind])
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

- (UITableViewCell *)fillWallpaperChooserCell:(UITableViewCell *)cell
										   at:(NSIndexPath *)path {
	if (path.row == 0) {
		cell.textLabel.text = TGStr_Wallpaper_SetCustomBackground();
		cell.detailTextLabel.text = [TGTheme shared].wallpaper ? TGStr_Wallpaper_Set() : TGStr_Stickers_SuggestNone();
		cell.detailTextLabel.textColor = [[TGTheme shared] cellDetailColour];
		[self markDisclosure:cell];
		return cell;
	}
	if (path.row == 1) {
		cell.textLabel.text = TGStr_Wallpaper_SetColor();
		[self markDisclosure:cell];
		return cell;
	}
	if (path.row == 2) {
		cell.textLabel.text = TGStr_Wallpaper_Gradient();
		[self markDisclosure:cell];
		return cell;
	}
	if (path.row == 3) {
		cell.textLabel.text = TGStr_Story_Editor_Blur_Title();
		UISwitch *toggle = [[UISwitch alloc] init];
		toggle.on = self.wallpaperBlurred;
		[toggle addTarget:self action:@selector(wallpaperBlurToggled:)
			forControlEvents:UIControlEventValueChanged];
		cell.accessoryView = toggle;
		cell.selectionStyle = UITableViewCellSelectionStyleNone;
		return cell;
	}
	[TGIcons actionButtonInCell:cell
						  title:TGStr_Conversation_Theme_ResetWallpaper()
						   kind:TGActionButtonKindDestructive
						 target:self
						 action:@selector(removeChatWallpaperPressed)];
	return cell;
}

@end
