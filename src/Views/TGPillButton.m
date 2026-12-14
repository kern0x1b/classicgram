#import "TGPillButton.h"

@implementation TGPillButton

+ (instancetype)pillButtonWithTitle:(NSString *)title target:(id)target action:(SEL)action {
	TGPillButton *button = [TGPillButton buttonWithType:UIButtonTypeCustom];
	button.layer.cornerRadius = 15;
	button.layer.borderWidth = 1.5f;
	button.layer.borderColor = [UIColor whiteColor].CGColor;
	button.titleLabel.font = [UIFont boldSystemFontOfSize:14];
	[button setTitle:title forState:UIControlStateNormal];
	[button setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
	[button addTarget:target action:action forControlEvents:UIControlEventTouchUpInside];
	return button;
}

@end
