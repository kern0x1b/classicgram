#import "TGEmptyStateView.h"

#import "TGTheme.h"

static const CGFloat kEmptyStateInset = 24.0f;
static const CGFloat kEmptyStateIconGap = 21.0f;
static const CGFloat kEmptyStateTextGap = 8.0f;
static const CGFloat kEmptyStateButtonGap = 18.0f;
static const CGFloat kEmptyStateButtonHeight = 38.0f;
static const CGFloat kEmptyStateButtonPadding = 32.0f;

@interface TGEmptyStateView ()

@property (nonatomic, copy) dispatch_block_t actionHandler;

@end

@implementation TGEmptyStateView

- (instancetype)initWithFrame:(CGRect)frame {
	self = [super initWithFrame:frame];
	if (!self)
		return nil;

	self.backgroundColor = [UIColor clearColor];

	_iconView = [[UIImageView alloc] initWithFrame:CGRectZero];
	[self addSubview:_iconView];

	_titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
	_titleLabel.backgroundColor = [UIColor clearColor];
	_titleLabel.font = [[TGTheme shared] emptyStateTitleFont];
	_titleLabel.textColor = [[TGTheme shared] emptyStateColour];
	_titleLabel.textAlignment = NSTextAlignmentCenter;
	_titleLabel.numberOfLines = 0;
	_titleLabel.lineBreakMode = NSLineBreakByWordWrapping;
	[self addSubview:_titleLabel];

	_bodyLabel = [[UILabel alloc] initWithFrame:CGRectZero];
	_bodyLabel.backgroundColor = [UIColor clearColor];
	_bodyLabel.font = [[TGTheme shared] emptyStateBodyFont];
	_bodyLabel.textColor = [[TGTheme shared] emptyStateColour];
	_bodyLabel.textAlignment = NSTextAlignmentCenter;
	_bodyLabel.numberOfLines = 0;
	_bodyLabel.lineBreakMode = NSLineBreakByWordWrapping;
	[self addSubview:_bodyLabel];

	_actionButton = [UIButton buttonWithType:UIButtonTypeCustom];
	_actionButton.titleLabel.font = [[TGTheme shared] emptyStateTitleFont];
	_actionButton.backgroundColor = [[TGTheme shared] accentColour];
	_actionButton.layer.cornerRadius = 6;
	_actionButton.clipsToBounds = YES;
	[_actionButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
	_actionButton.hidden = YES;
	[self addSubview:_actionButton];

	return self;
}

- (void)setActionTitle:(NSString *)title handler:(dispatch_block_t)handler {
	self.actionHandler = handler;
	[self.actionButton removeTarget:self action:@selector(actionTapped) forControlEvents:UIControlEventTouchUpInside];
	[self.actionButton addTarget:self action:@selector(actionTapped) forControlEvents:UIControlEventTouchUpInside];
	[self.actionButton setTitle:title forState:UIControlStateNormal];
	[self setNeedsLayout];
}

- (void)actionTapped {
	if (self.actionHandler)
		self.actionHandler();
}

- (void)centerInBounds:(CGRect)bounds width:(CGFloat)width {
	CGFloat height = [self layoutForWidth:width top:0 apply:NO];
	self.frame = CGRectMake(CGRectGetMinX(bounds) + floor((bounds.size.width - width) / 2),
		CGRectGetMinY(bounds) + floor((bounds.size.height - height) / 2), width, height);
	[self setNeedsLayout];
}

- (void)layoutSubviews {
	[super layoutSubviews];
	CGFloat width = self.bounds.size.width;
	CGFloat height = [self layoutForWidth:width top:0 apply:NO];
	CGFloat top = MAX(0.0f, floor((self.bounds.size.height - height) / 2));
	[self layoutForWidth:width top:top apply:YES];
}

- (CGFloat)layoutForWidth:(CGFloat)width top:(CGFloat)top apply:(BOOL)apply {
	CGFloat textWidth = width - 2 * kEmptyStateInset;
	BOOL hasIcon = self.iconView.image != nil;
	CGSize iconSize = hasIcon ? self.iconView.image.size : CGSizeZero;
	BOOL hasTitle = self.titleLabel.text.length > 0;
	CGSize titleSize = hasTitle ? [self.titleLabel sizeThatFits:CGSizeMake(textWidth, CGFLOAT_MAX)] : CGSizeZero;
	BOOL hasBody = self.bodyLabel.text.length > 0;
	CGSize bodySize = hasBody ? [self.bodyLabel sizeThatFits:CGSizeMake(textWidth, CGFLOAT_MAX)] : CGSizeZero;
	BOOL hasButton = [self.actionButton titleForState:UIControlStateNormal].length > 0;
	CGFloat buttonWidth = 0;
	if (hasButton) {
		CGSize fits = [self.actionButton.titleLabel sizeThatFits:CGSizeMake(textWidth, kEmptyStateButtonHeight)];
		buttonWidth = MIN(textWidth, fits.width + kEmptyStateButtonPadding);
	}

	CGFloat height = titleSize.height;
	if (hasIcon)
		height += iconSize.height + kEmptyStateIconGap;
	if (hasBody)
		height += kEmptyStateTextGap + bodySize.height;
	if (hasButton)
		height += kEmptyStateButtonGap + kEmptyStateButtonHeight;

	if (!apply)
		return height;

	self.iconView.hidden = !hasIcon;
	self.titleLabel.hidden = !hasTitle;
	self.bodyLabel.hidden = !hasBody;
	self.actionButton.hidden = !hasButton;

	CGFloat y = top;
	if (hasIcon) {
		self.iconView.frame = CGRectMake((int)((width - iconSize.width) / 2), y, iconSize.width, iconSize.height);
		y += iconSize.height + kEmptyStateIconGap;
	}
	self.titleLabel.frame = CGRectMake(kEmptyStateInset, y, textWidth, titleSize.height);
	y += titleSize.height;
	if (hasBody) {
		y += kEmptyStateTextGap;
		self.bodyLabel.frame = CGRectMake(kEmptyStateInset, y, textWidth, bodySize.height);
		y += bodySize.height;
	}
	if (hasButton) {
		y += kEmptyStateButtonGap;
		self.actionButton.frame = CGRectMake((int)((width - buttonWidth) / 2), y, buttonWidth, kEmptyStateButtonHeight);
	}
	return height;
}

@end
