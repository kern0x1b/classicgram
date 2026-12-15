#import "TGCallButton.h"

@implementation TGCallButton

+ (UIButton *)buttonWithTitle:(NSString *)title asset:(NSString *)asset
						 frame:(CGRect)frame
							 target:(id)target
							 action:(SEL)action {
	UIImage *raw = [UIImage imageNamed:[asset stringByAppendingString:@".png"]];
	UIImage *rawHighlighted = [UIImage imageNamed:
			[asset stringByAppendingString:@"_Highlighted.png"]];

	BOOL centreStretch = [asset isEqualToString:@"MenuRedButton"];
	NSInteger topCap = centreStretch ? (NSInteger)(raw.size.height / 2) : 0;
	NSInteger topCapHighlighted = centreStretch ? (NSInteger)(rawHighlighted.size.height / 2) : 0;

	UIImage *bg = [raw stretchableImageWithLeftCapWidth:(NSInteger)(raw.size.width / 2)
										   topCapHeight:topCap];
	UIImage *backgroundHighlighted = [rawHighlighted
		stretchableImageWithLeftCapWidth:(NSInteger)(rawHighlighted.size.width / 2)
							topCapHeight:topCapHighlighted];

	UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
	button.frame = frame;
	button.exclusiveTouch = YES;
	button.adjustsImageWhenDisabled = NO;
	[button setBackgroundImage:bg forState:UIControlStateNormal];
	[button setBackgroundImage:backgroundHighlighted forState:UIControlStateHighlighted];
	[button setBackgroundImage:backgroundHighlighted forState:UIControlStateSelected];
	[button setBackgroundImage:backgroundHighlighted
					  forState:UIControlStateSelected | UIControlStateHighlighted];
	[button setTitle:title forState:UIControlStateNormal];

	if ([asset isEqualToString:@"GroupedActionButton"]) {
		[button setTitleColor:[UIColor colorWithRed:0x4a / 255.0f green:0x65 / 255.0f
											   blue:0x87 / 255.0f
											  alpha:1.0f]
					 forState:UIControlStateNormal];
		[button setTitleShadowColor:[UIColor colorWithWhite:1.0f alpha:0.45f]
						   forState:UIControlStateNormal];
		[button setTitleColor:[UIColor whiteColor] forState:UIControlStateHighlighted];
		[button setTitleShadowColor:[UIColor clearColor] forState:UIControlStateHighlighted];
		[button setTitleColor:[UIColor whiteColor] forState:UIControlStateSelected];
		[button setTitleShadowColor:[UIColor clearColor] forState:UIControlStateSelected];
		[button setTitleColor:[UIColor whiteColor]
					 forState:UIControlStateSelected | UIControlStateHighlighted];
		button.titleLabel.font = [UIFont boldSystemFontOfSize:14];
		button.titleLabel.shadowOffset = CGSizeMake(0, 1);
	} else {
		BOOL green = [asset isEqualToString:@"GroupedActionButtonGreen"];
		UIColor *shadow = green
			? [UIColor colorWithRed:0x12 / 255.0f green:0x46 / 255.0f blue:0x06 / 255.0f alpha:0.3f]
			: [UIColor colorWithRed:0xa1 / 255.0f green:0x06 / 255.0f blue:0x03 / 255.0f alpha:0.5f];
		[button setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
		[button setTitleColor:[UIColor whiteColor] forState:UIControlStateHighlighted];
		[button setTitleShadowColor:shadow forState:UIControlStateNormal];
		[button setTitleShadowColor:shadow forState:UIControlStateHighlighted];
		button.titleLabel.font = [UIFont boldSystemFontOfSize:green ? 16 : 17];
		button.titleLabel.shadowOffset = CGSizeMake(0, -1);
	}

	[button addTarget:target action:action forControlEvents:UIControlEventTouchUpInside];
	return button;
}

@end
