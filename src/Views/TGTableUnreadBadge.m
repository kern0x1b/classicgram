#import "TGTableUnreadBadge.h"

#import "TGLocalization.h"

UIView *TGTableUnreadBadge(NSInteger count) {
	if (count <= 0)
		return nil;
	NSString *text = count > 999 ? @"999+" : [NSString stringWithFormat:@"%ld", (long)count];
	UILabel *label = [[UILabel alloc] init];
	label.text = text;
	label.font = [UIFont boldSystemFontOfSize:13];
	label.textColor = [UIColor whiteColor];
	label.textAlignment = NSTextAlignmentCenter;
	label.backgroundColor = [UIColor colorWithWhite:0.6f alpha:1.0f];
	[label sizeToFit];
	CGFloat width = MAX(22.0f, label.bounds.size.width + 12);
	label.frame = CGRectMake(0, 0, width, 20);
	label.layer.cornerRadius = 10.0f;
	label.clipsToBounds = YES;
	label.transform = TGLocalizedIsRTL() ? CGAffineTransformMakeScale(-1, 1) : CGAffineTransformIdentity;
	return label;
}
