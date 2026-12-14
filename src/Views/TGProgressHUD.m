#import "TGProgressHUD.h"
#import <QuartzCore/QuartzCore.h>

static const CGFloat kProgressHUDSide = 100.0f;
static const CGFloat kProgressHUDRadius = 12.0f;
static const CGFloat kProgressHUDTextHeight = 20.0f;
static const CGFloat kProgressHUDTextBottom = 10.0f;
static const CGFloat kProgressHUDSpinnerLift = 8.0f;
static const NSTimeInterval kProgressHUDFade = 0.3;

@interface TGProgressHUD ()
@property (nonatomic, strong) UIView *box;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@property (nonatomic, strong) UILabel *label;
@end

@implementation TGProgressHUD

+ (TGProgressHUD *)showInView:(UIView *)view blocking:(BOOL)blocking {
	TGProgressHUD *hud = [[TGProgressHUD alloc] initWithFrame:view.bounds];
	hud.userInteractionEnabled = blocking;
	hud.alpha = 0.0f;
	[view addSubview:hud];
	[UIView animateWithDuration:kProgressHUDFade delay:0.0
						options:UIViewAnimationOptionBeginFromCurrentState
					 animations:^{ hud.alpha = 1.0f; }
					 completion:nil];
	return hud;
}

- (instancetype)initWithFrame:(CGRect)frame {
	self = [super initWithFrame:frame];
	if (!self)
		return nil;
	self.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	self.backgroundColor = [UIColor clearColor];

	self.box = [[UIView alloc] initWithFrame:CGRectMake(
		floor((frame.size.width - kProgressHUDSide) / 2),
		floor((frame.size.height - kProgressHUDSide) / 2),
		kProgressHUDSide, kProgressHUDSide)];
	self.box.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin |
		UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
	self.box.backgroundColor = [UIColor colorWithWhite:0.0f alpha:0.7f];
	self.box.layer.cornerRadius = kProgressHUDRadius;
	[self addSubview:self.box];

	self.spinner = [[UIActivityIndicatorView alloc]
		initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleWhiteLarge];
	[self.spinner startAnimating];
	[self.box addSubview:self.spinner];

	self.label = [[UILabel alloc] initWithFrame:CGRectMake(0,
		kProgressHUDSide - kProgressHUDTextBottom - kProgressHUDTextHeight,
		kProgressHUDSide, kProgressHUDTextHeight)];
	self.label.textAlignment = NSTextAlignmentCenter;
	self.label.font = [UIFont boldSystemFontOfSize:15];
	self.label.textColor = [UIColor whiteColor];
	self.label.backgroundColor = [UIColor clearColor];
	self.label.hidden = YES;
	[self.box addSubview:self.label];

	[self layoutSpinner];
	return self;
}

- (void)setText:(NSString *)text {
	_text = [text copy];
	self.label.text = text;
	self.label.hidden = text.length == 0;
	[self layoutSpinner];
}

- (void)layoutSpinner {
	CGFloat top = self.label.hidden ? 0 : kProgressHUDSpinnerLift;
	self.spinner.center = CGPointMake(kProgressHUDSide / 2, kProgressHUDSide / 2 - top);
	self.spinner.frame = CGRectIntegral(self.spinner.frame);
}

- (void)dismiss {
	[UIView animateWithDuration:kProgressHUDFade delay:0.0
						options:UIViewAnimationOptionBeginFromCurrentState
					 animations:^{ self.alpha = 0.0f; }
					 completion:^(BOOL finished) {
						 [self removeFromSuperview];
					 }];
}

@end
