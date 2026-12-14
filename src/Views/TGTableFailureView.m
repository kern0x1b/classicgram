#import "TGTableFailureView.h"
#import "TGTheme.h"

static const CGFloat TGTableFailureInset = 32;
static const CGFloat TGTableFailureGap = 16;
static const CGFloat TGTableFailureButtonHeight = 44;

@interface TGTableFailureView ()

@property (nonatomic, strong) UILabel *messageLabel;
@property (nonatomic, strong) UIButton *retryButton;
@property (nonatomic, copy) dispatch_block_t retryAction;

@end

@implementation TGTableFailureView

- (instancetype)initWithText:(NSString *)text retryTitle:(NSString *)retryTitle retry:(dispatch_block_t)retry {
	self = [super initWithFrame:CGRectZero];
	if (self) {
		self.backgroundColor = [UIColor clearColor];
		_retryAction = [retry copy];

		_messageLabel = [[UILabel alloc] initWithFrame:CGRectZero];
		_messageLabel.backgroundColor = [UIColor clearColor];
		_messageLabel.textAlignment = NSTextAlignmentCenter;
		_messageLabel.numberOfLines = 0;
		_messageLabel.font = [UIFont systemFontOfSize:14];
		_messageLabel.textColor = [[TGTheme shared] secondaryTextColour];
		_messageLabel.text = text;
		[self addSubview:_messageLabel];

		_retryButton = [UIButton buttonWithType:UIButtonTypeCustom];
		_retryButton.titleLabel.font = [UIFont boldSystemFontOfSize:15];
		[_retryButton setTitle:retryTitle forState:UIControlStateNormal];
		[_retryButton setTitleColor:[[TGTheme shared] accentColour] forState:UIControlStateNormal];
		[_retryButton addTarget:self action:@selector(retryTapped) forControlEvents:UIControlEventTouchUpInside];
		[self addSubview:_retryButton];
	}
	return self;
}

- (void)layoutSubviews {
	[super layoutSubviews];
	CGFloat width = self.bounds.size.width - 2 * TGTableFailureInset;
	CGSize messageSize = [self.messageLabel sizeThatFits:CGSizeMake(width, CGFLOAT_MAX)];
	CGFloat total = messageSize.height + TGTableFailureGap + TGTableFailureButtonHeight;
	CGFloat top = floor((self.bounds.size.height - total) / 2);
	if (top < 0)
		top = 0;
	self.messageLabel.frame = CGRectMake(TGTableFailureInset, top, width, messageSize.height);
	self.retryButton.frame = CGRectMake(TGTableFailureInset, top + messageSize.height + TGTableFailureGap, width, TGTableFailureButtonHeight);
}

- (void)retryTapped {
	if (self.retryAction)
		self.retryAction();
}

@end
