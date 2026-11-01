#import "TGDemoSupport.h"

void TGDemoRefuseOutwardAction(void) {
	UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Demo" message:@"Not available in demo" delegate:nil cancelButtonTitle:@"OK" otherButtonTitles:nil];
	[alert show];
}

UIView *TGDemoFooterView(CGFloat width) {
	UIView *footer = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, 60)];
	UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(0, 16, width, 20)];
	label.text = @"DEMO";
	label.font = [UIFont boldSystemFontOfSize:13];
	label.textColor = [UIColor grayColor];
	label.backgroundColor = [UIColor clearColor];
	label.textAlignment = NSTextAlignmentCenter;
	label.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	[footer addSubview:label];
	return footer;
}
