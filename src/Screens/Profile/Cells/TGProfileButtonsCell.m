#import "TGProfileButtonsCell.h"
#import "TGProfileButtonsRowData.h"
#import "TGProfileStyle.h"
#import "TGHexColour.h"

@interface TGProfileButtonsCell ()

@property (nonatomic, strong) UIButton *leftButton;
@property (nonatomic, strong) UIButton *rightButton;
@property (nonatomic, strong) TGProfileButtonsRowData *rowData;

@end

@implementation TGProfileButtonsCell

- (UIButton *)makeButton {
	UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
	[button setBackgroundImage:TGProfileStretched(@"GroupedActionButton.png")
					  forState:UIControlStateNormal];
	[button setBackgroundImage:TGProfileStretched(@"GroupedActionButton_Highlighted.png")
					  forState:UIControlStateHighlighted];
	[button setTitleColor:TGColourFromHex(0x4a6587) forState:UIControlStateNormal];
	[button setTitleShadowColor:[[UIColor whiteColor] colorWithAlphaComponent:0.45f]
					   forState:UIControlStateNormal];
	[button setTitleColor:[UIColor whiteColor] forState:UIControlStateHighlighted];
	[button setTitleShadowColor:[UIColor clearColor] forState:UIControlStateHighlighted];
	button.titleLabel.font = [UIFont boldSystemFontOfSize:14];
	button.titleLabel.shadowOffset = CGSizeMake(0, 1);
	button.adjustsImageWhenDisabled = NO;
	button.exclusiveTouch = YES;
	return button;
}

- (instancetype)initWithStyle:(UITableViewCellStyle)style
			  reuseIdentifier:(NSString *)reuseIdentifier {
	if ((self = [super initWithStyle:style reuseIdentifier:reuseIdentifier])) {
		self.selectionStyle = UITableViewCellSelectionStyleNone;
		self.backgroundColor = [UIColor clearColor];
		self.backgroundView = [[UIView alloc] initWithFrame:CGRectZero];
		self.backgroundView.backgroundColor = [UIColor clearColor];
		_leftButton = [self makeButton];
		_rightButton = [self makeButton];
		[_leftButton addTarget:self action:@selector(leftTapped:)
			  forControlEvents:UIControlEventTouchUpInside];
		[_rightButton addTarget:self action:@selector(rightTapped:)
			   forControlEvents:UIControlEventTouchUpInside];
		[self.contentView addSubview:_leftButton];
		[self.contentView addSubview:_rightButton];
	}
	return self;
}

- (void)configureWithSlotData:(id<TGTableSlotData>)data {
	TGProfileButtonsRowData *row = (TGProfileButtonsRowData *)data;
	self.rowData = row;
	[self configureButton:self.leftButton title:row.leftTitle enabled:row.leftEnabled hidden:NO];
	[self configureButton:self.rightButton title:row.rightTitle enabled:row.rightEnabled
		hidden:row.rightAction == TGProfileActionNone];
	[self setNeedsLayout];
}

- (void)configureButton:(UIButton *)button title:(NSString *)title enabled:(BOOL)enabled hidden:(BOOL)hidden {
	button.hidden = hidden;
	button.enabled = enabled;
	button.alpha = enabled ? 1.0f : 0.7f;
	[button setTitle:title forState:UIControlStateNormal];
}

- (void)leftTapped:(UIButton *)button {
	self.rowData.tapped(self.rowData.leftAction, button);
}

- (void)rightTapped:(UIButton *)button {
	self.rowData.tapped(self.rowData.rightAction, button);
}

- (void)layoutSubviews {
	[super layoutSubviews];
	CGFloat contentWidth = self.contentView.bounds.size.width;
	CGFloat height = kButtonsRowHeight;
	if (!_leftButton.hidden && !_rightButton.hidden) {
		CGFloat buttonWidth = floor((contentWidth - kButtonGutter) / 2);
		_leftButton.frame = CGRectMake(0, 0, buttonWidth, height);
		_rightButton.frame = CGRectMake(contentWidth - buttonWidth, 0,
			buttonWidth, height);
	} else if (!_leftButton.hidden) {
		_leftButton.frame = CGRectMake(0, 0, contentWidth, height);
	} else if (!_rightButton.hidden) {
		_rightButton.frame = CGRectMake(0, 0, contentWidth, height);
	}
}

@end
