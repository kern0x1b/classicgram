#import "UGTitledButton.h"
#import "UGTableKit.h"

@implementation UGTitledButton

+ (instancetype)buttonWithTitle:(NSString *)title selected:(BOOL)selected {
	UGTitledButton *button = [[self alloc] initWithFrame:CGRectZero];
	button.titleLabel.font = [UIFont boldSystemFontOfSize:12];
	[button setTitle:title forState:UIControlStateNormal];
	[[UGTableKit environment] styleScopeButton:button selected:selected];
	return button;
}

@end
