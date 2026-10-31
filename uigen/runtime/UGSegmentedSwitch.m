#import "UGSegmentedSwitch.h"
#import "UGHexColour.h"
#import "UGTableKit.h"

@interface UGSegmentedSwitch ()
@property (nonatomic, assign, readwrite) UGSegmentedStyle style;
@property (nonatomic, assign, readwrite) BOOL divided;
@property (nonatomic, strong) NSMutableArray *segmentButtons;
@property (nonatomic, strong) NSMutableArray *dividers;
@end

@implementation UGSegmentedSwitch

static UIImage *UGSegmentedArt(NSString *name, int leftCap) {
	return [[UIImage imageNamed:name] stretchableImageWithLeftCapWidth:leftCap topCapHeight:0];
}

static UIView *UGSegmentedMakeGroupDivider(void) {
	UIView *divider = [[UIView alloc] initWithFrame:CGRectZero];
	NSArray *names = [NSArray arrayWithObjects:@"ButtonGroupDivider.png",
		@"ButtonGroupDivider_LeftHighlighted.png",
		@"ButtonGroupDivider_RightHighlighted.png", nil];
	for (NSString *name in names) {
		UIImageView *layer = [[UIImageView alloc] initWithImage:UGSegmentedArt(name, 6)];
		[divider addSubview:layer];
	}
	return divider;
}

- (instancetype)initWithStyle:(UGSegmentedStyle)style divided:(BOOL)divided {
	self = [super initWithFrame:CGRectZero];
	if (self) {
		self.style = style;
		self.divided = divided;
		self.segmentButtons = [NSMutableArray array];
		self.dividers = [NSMutableArray array];
	}
	return self;
}

- (void)setTitles:(NSArray *)titles {
	_titles = [titles copy];
	NSUInteger count = titles.count;
	if (self.segmentButtons.count != count)
		[self rebuildSegments:count];
	for (NSUInteger index = 0; index < count; index++)
		[[self.segmentButtons objectAtIndex:index] setTitle:[titles objectAtIndex:index] forState:UIControlStateNormal];
	[self updateSegments];
	[self setNeedsLayout];
}

- (void)setSelectedSegmentIndex:(NSInteger)selectedSegmentIndex {
	_selectedSegmentIndex = selectedSegmentIndex;
	[self updateSegments];
}

- (void)setFiresOnTouchDown:(BOOL)firesOnTouchDown {
	_firesOnTouchDown = firesOnTouchDown;
	for (UIButton *button in self.segmentButtons) {
		[button removeTarget:self action:@selector(segmentTapped:) forControlEvents:UIControlEventAllTouchEvents];
		[button addTarget:self action:@selector(segmentTapped:) forControlEvents:[self segmentEvents]];
	}
}

- (UIControlEvents)segmentEvents {
	return self.firesOnTouchDown ? UIControlEventTouchDown : UIControlEventTouchUpInside;
}

- (BOOL)hasDividers {
	if (self.style == UGSegmentedStyleButtonGroup)
		return YES;
	return self.style == UGSegmentedStyleScopePlates && self.divided;
}

- (void)rebuildSegments:(NSUInteger)count {
	for (UIView *view in self.subviews)
		[view removeFromSuperview];
	[self.segmentButtons removeAllObjects];
	[self.dividers removeAllObjects];
	for (NSUInteger index = 0; index < count; index++) {
		UIButton *button = [self makeSegmentButtonWithIndex:index];
		[self addSubview:button];
		[self.segmentButtons addObject:button];
		if (index + 1 < count && [self hasDividers]) {
			UIView *divider = [self makeDivider];
			[self addSubview:divider];
			[self.dividers addObject:divider];
		}
	}
}

- (UIButton *)makeSegmentButtonWithIndex:(NSUInteger)index {
	UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
	button.exclusiveTouch = YES;
	button.tag = (NSInteger)index;
	button.adjustsImageWhenDisabled = NO;
	button.adjustsImageWhenHighlighted = NO;
	[button addTarget:self action:@selector(segmentTapped:) forControlEvents:[self segmentEvents]];
	switch (self.style) {
		case UGSegmentedStyleButtonGroup:
			[self styleGroupButton:button];
			break;
		case UGSegmentedStyleScopePlates:
			button.titleLabel.font = [UIFont boldSystemFontOfSize:12];
			break;
		case UGSegmentedStylePillTabs:
			button.titleLabel.font = [UIFont boldSystemFontOfSize:13];
			button.titleLabel.adjustsFontSizeToFitWidth = YES;
			button.titleLabel.minimumFontSize = 9;
			break;
	}
	return button;
}

- (void)styleGroupButton:(UIButton *)button {
	UIColor *shadowColour = [UGColourFromHex(0x0e284d) colorWithAlphaComponent:0.4f];
	button.titleLabel.font = [UIFont boldSystemFontOfSize:12];
	[button setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
	[button setTitleColor:[UIColor whiteColor] forState:UIControlStateHighlighted];
	[button setTitleShadowColor:shadowColour forState:UIControlStateNormal];
	[button setTitleShadowColor:shadowColour forState:UIControlStateHighlighted];
	button.titleLabel.shadowOffset = CGSizeMake(0, -1);
}

- (UIView *)makeDivider {
	if (self.style == UGSegmentedStyleScopePlates) {
		UIImageView *divider = [[UIImageView alloc] initWithFrame:CGRectZero];
		divider.hidden = YES;
		return divider;
	}
	return UGSegmentedMakeGroupDivider();
}

- (void)updateSegments {
	NSUInteger count = self.segmentButtons.count;
	for (NSUInteger index = 0; index < count; index++) {
		UIButton *button = [self.segmentButtons objectAtIndex:index];
		BOOL selected = (NSInteger)index == self.selectedSegmentIndex;
		switch (self.style) {
			case UGSegmentedStyleButtonGroup:
				[self updateGroupButton:button index:index count:count selected:selected];
				break;
			case UGSegmentedStyleScopePlates:
				[[UGTableKit environment] styleScopeButton:button selected:selected];
				break;
			case UGSegmentedStylePillTabs:
				[self updatePillButton:button selected:selected];
				break;
		}
	}
	if (self.style == UGSegmentedStyleScopePlates)
		[self updateScopeDividers];
	else
		[self updateGroupDividers];
}

- (void)updateGroupButton:(UIButton *)button index:(NSUInteger)index count:(NSUInteger)count selected:(BOOL)selected {
	NSString *normalName = @"ButtonGroupCenter.png";
	NSString *highlightedName = @"ButtonGroupCenter_Highlighted.png";
	int leftCap = 1;
	if (index == 0) {
		normalName = @"ButtonGroupLeft.png";
		highlightedName = @"ButtonGroupLeft_Highlighted.png";
		leftCap = 8;
	} else if (index == count - 1) {
		normalName = @"ButtonGroupRight.png";
		highlightedName = @"ButtonGroupRight_Highlighted.png";
	}
	UIImage *shown = UGSegmentedArt(selected ? highlightedName : normalName, leftCap);
	[button setBackgroundImage:shown forState:UIControlStateNormal];
	[button setBackgroundImage:shown forState:UIControlStateHighlighted];
}

- (void)updatePillButton:(UIButton *)button selected:(BOOL)selected {
	button.backgroundColor = selected ? [[UGTableKit environment] accentColour] : [UIColor clearColor];
	[button setTitleColor:(selected ? [UIColor whiteColor] : [[UGTableKit environment] accentColour]) forState:UIControlStateNormal];
}

- (void)updateScopeDividers {
	for (NSUInteger index = 0; index < self.dividers.count; index++) {
		UIImageView *divider = [self.dividers objectAtIndex:index];
		UIImage *art = nil;
		if (self.selectedSegmentIndex == (NSInteger)index)
			art = [UIImage imageNamed:@"SearchScopeBarScopeDividerLeft.png"];
		else if (self.selectedSegmentIndex == (NSInteger)index + 1)
			art = [UIImage imageNamed:@"SearchScopeBarScopeDividerRight.png"];
		divider.image = art;
		divider.hidden = art == nil;
	}
}

- (void)updateGroupDividers {
	for (NSUInteger index = 0; index < self.dividers.count; index++) {
		UIView *divider = [self.dividers objectAtIndex:index];
		NSUInteger lit = 0;
		if (self.selectedSegmentIndex == (NSInteger)index)
			lit = 1;
		else if (self.selectedSegmentIndex == (NSInteger)index + 1)
			lit = 2;
		for (NSUInteger layer = 0; layer < divider.subviews.count; layer++)
			[[divider.subviews objectAtIndex:layer] setAlpha:(layer == lit ? 1.0f : 0.0f)];
	}
}

- (void)segmentTapped:(UIButton *)button {
	if (button.tag == self.selectedSegmentIndex)
		return;
	self.selectedSegmentIndex = button.tag;
	[self sendActionsForControlEvents:UIControlEventValueChanged];
}

- (CGSize)sizeThatFits:(CGSize)size {
	if (self.style == UGSegmentedStyleButtonGroup)
		return UGSegmentedGroupNaturalSize(self.segmentButtons.count);
	return CGSizeMake(size.width, UGSegmentedControlHeight(self.style));
}

- (void)layoutSubviews {
	[super layoutSubviews];
	CGSize size = self.bounds.size;
	NSUInteger count = self.segmentButtons.count;
	for (NSUInteger index = 0; index < count; index++) {
		UIButton *button = [self.segmentButtons objectAtIndex:index];
		button.frame = UGSegmentedSegmentFrame(self.style, index, count, size, self.inset);
	}
	if (self.style == UGSegmentedStyleScopePlates)
		[self layoutScopeDividers:size];
	else
		[self layoutGroupDividers:size count:count];
}

- (void)layoutScopeDividers:(CGSize)size {
	for (NSUInteger index = 0; index < self.dividers.count; index++) {
		UIImageView *divider = [self.dividers objectAtIndex:index];
		UIButton *right = [self.segmentButtons objectAtIndex:index + 1];
		CGFloat width = divider.image ? divider.image.size.width : 0;
		divider.frame = CGRectMake(CGRectGetMinX(right.frame) - (CGFloat)(int)(width / 2), 0, width, size.height);
	}
}

- (void)layoutGroupDividers:(CGSize)size count:(NSUInteger)count {
	for (NSUInteger index = 0; index < self.dividers.count; index++) {
		UIView *divider = [self.dividers objectAtIndex:index];
		divider.frame = UGSegmentedDividerFrame(self.style, index, count, size, self.inset);
		for (UIView *layer in divider.subviews)
			layer.frame = divider.bounds;
	}
}

@end
