#import "TGInAppBannerView.h"
#import "TGTheme.h"
#import <QuartzCore/QuartzCore.h>

static const CGFloat kInAppBannerHeight = 56.0f;
static const CGFloat kInAppBannerInset = 12.0f;
static const NSTimeInterval kInAppBannerSeconds = 3.0;
static const NSTimeInterval kInAppBannerShowDuration = 0.25;
static const NSTimeInterval kInAppBannerHideDuration = 0.2;

static __weak TGInAppBannerView *sCurrentBanner = nil;

@interface TGInAppBannerView ()
@property (nonatomic, copy) void (^onTap)(void);
@end

@implementation TGInAppBannerView

+ (void)showInView:(UIView *)view title:(NSString *)title body:(NSString *)body onTap:(void (^)(void))onTap {
	[self dismiss];

	CGFloat width = view.bounds.size.width;
	TGInAppBannerView *banner = [[TGInAppBannerView alloc] initWithFrame:
			CGRectMake(0, -kInAppBannerHeight, width, kInAppBannerHeight)];
	banner.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	banner.onTap = onTap;
	banner.backgroundColor = [[TGTheme shared] listBackgroundColour];
	banner.layer.shadowColor = [UIColor blackColor].CGColor;
	banner.layer.shadowOpacity = 0.3f;
	banner.layer.shadowOffset = CGSizeMake(0, 1);
	banner.layer.shadowRadius = 3;

	UILabel *titleLabel = [[UILabel alloc] initWithFrame:
			CGRectMake(kInAppBannerInset, 6, width - kInAppBannerInset * 2, 18)];
	titleLabel.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	titleLabel.font = [UIFont boldSystemFontOfSize:14];
	titleLabel.textColor = [[TGTheme shared] primaryTextColour];
	titleLabel.backgroundColor = [UIColor clearColor];
	titleLabel.text = title;
	[banner addSubview:titleLabel];

	UILabel *bodyLabel = [[UILabel alloc] initWithFrame:
			CGRectMake(kInAppBannerInset, 26, width - kInAppBannerInset * 2, 24)];
	bodyLabel.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	bodyLabel.font = [UIFont systemFontOfSize:13];
	bodyLabel.textColor = [[TGTheme shared] secondaryTextColour];
	bodyLabel.backgroundColor = [UIColor clearColor];
	bodyLabel.numberOfLines = 1;
	bodyLabel.lineBreakMode = NSLineBreakByTruncatingTail;
	bodyLabel.text = body;
	[banner addSubview:bodyLabel];

	[banner addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:banner action:@selector(tapped)]];
	[view addSubview:banner];
	sCurrentBanner = banner;

	CGRect resting = banner.frame;
	resting.origin.y = 0;
	[UIView animateWithDuration:kInAppBannerShowDuration animations:^{
		banner.frame = resting;
	}];
	[self performSelector:@selector(dismissIfCurrent:) withObject:banner afterDelay:kInAppBannerSeconds];
}

+ (void)dismissIfCurrent:(TGInAppBannerView *)banner {
	if (sCurrentBanner == banner)
		[self dismiss];
}

+ (void)dismiss {
	TGInAppBannerView *banner = sCurrentBanner;
	if (!banner)
		return;
	sCurrentBanner = nil;
	[NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(dismissIfCurrent:) object:banner];
	CGRect hidden = banner.frame;
	hidden.origin.y = -hidden.size.height;
	[UIView animateWithDuration:kInAppBannerHideDuration animations:^{
		banner.frame = hidden;
	} completion:^(BOOL finished) {
		[banner removeFromSuperview];
	}];
}

- (void)tapped {
	void (^onTap)(void) = self.onTap;
	[TGInAppBannerView dismiss];
	if (onTap)
		onTap();
}

@end
