#import "TGLoadFailureView.h"

#import "TGEmptyStateView.h"

static const NSInteger kTGLoadFailureViewTag = 0x4c46;
static const CGFloat kTGLoadFailureInset = 24.0f;

@implementation TGLoadFailureView

+ (void)showInView:(UIView *)host text:(NSString *)text {
	[[host viewWithTag:kTGLoadFailureViewTag] removeFromSuperview];
	TGEmptyStateView *state = [[TGEmptyStateView alloc] initWithFrame:host.bounds];
	state.tag = kTGLoadFailureViewTag;
	state.titleLabel.text = text;
	state.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	[state centerInBounds:host.bounds width:CGRectGetWidth(host.bounds) - 2 * kTGLoadFailureInset];
	[host addSubview:state];
}

+ (void)hideInView:(UIView *)host {
	[[host viewWithTag:kTGLoadFailureViewTag] removeFromSuperview];
}

@end
