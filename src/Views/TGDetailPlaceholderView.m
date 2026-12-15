#import "TGDetailPlaceholderView.h"
#import "TGTheme.h"
#import "TGNotificationCatalog.h"
#import "TGStrings.h"
#import "TGCapabilities.h"

@interface TGDetailPlaceholderView ()
@property (nonatomic, strong) UIImageView *wallpaperView;
@property (nonatomic, strong) UILabel *emptyLabel;
@property (nonatomic, strong) id themeObserver;
@end

@implementation TGDetailPlaceholderView

- (instancetype)initWithFrame:(CGRect)frame {
	self = [super initWithFrame:frame];
	if (self) {
		self.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;

		UIImageView *wallpaperView = [[UIImageView alloc] initWithFrame:self.bounds];
		wallpaperView.contentMode = UIViewContentModeScaleAspectFill;
		wallpaperView.clipsToBounds = YES;
		wallpaperView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
		[self addSubview:wallpaperView];
		self.wallpaperView = wallpaperView;

		UILabel *label = [[UILabel alloc] initWithFrame:self.bounds];
		label.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
		label.backgroundColor = [UIColor clearColor];
		label.textAlignment = NSTextAlignmentCenter;
		label.numberOfLines = 0;
		label.font = [UIFont systemFontOfSize:22];
		label.text = TGStr_ChatList_StartMessaging();
		[self addSubview:label];
		self.emptyLabel = label;

		__weak typeof(self) weakSelf = self;
		self.themeObserver = [TGThemeChanged observeOnMainQueue:^{
			[weakSelf applyTheme];
		}];
		[self applyTheme];
	}
	return self;
}

- (void)dealloc {
	if (self.themeObserver)
		[[NSNotificationCenter defaultCenter] removeObserver:self.themeObserver];
}

- (void)applyTheme {
	TGTheme *theme = [TGTheme shared];
	self.backgroundColor = [theme chatBackgroundColour];
	self.wallpaperView.image = [TGCapabilities canShowWallpaper] ? [theme wallpaper] : nil;
	self.emptyLabel.textColor = [UIColor colorWithWhite:0.55f alpha:1.0f];
	self.emptyLabel.shadowColor = [UIColor colorWithWhite:1.0f alpha:0.7f];
	self.emptyLabel.shadowOffset = CGSizeMake(0, 1);
}

@end
