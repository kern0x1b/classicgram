#import "TGButtonGroupSwitch.h"
#import "TGButtonGroupMetrics.h"
#import "TGHexColour.h"

@interface TGButtonGroupSwitch ()
@property (nonatomic, strong) NSMutableArray *segmentButtons;
@property (nonatomic, strong) NSMutableArray *dividers;
@end

@implementation TGButtonGroupSwitch

static UIImage *TGButtonGroupArt(NSString *name, int leftCap) {
	return [[UIImage imageNamed:name] stretchableImageWithLeftCapWidth:leftCap topCapHeight:0];
}

static UIView *TGButtonGroupMakeDivider(void) {
	UIView *divider = [[UIView alloc] initWithFrame:CGRectZero];
	NSArray *names = [NSArray arrayWithObjects:@"ButtonGroupDivider.png",
		@"ButtonGroupDivider_LeftHighlighted.png",
		@"ButtonGroupDivider_RightHighlighted.png", nil];
	for (NSString *name in names) {
		UIImageView *layer = [[UIImageView alloc] initWithImage:TGButtonGroupArt(name, 6)];
		[divider addSubview:layer];
	}
	return divider;
}

- (instancetype)initWithFrame:(CGRect)frame {
	self = [super initWithFrame:frame];
	if (self) {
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

- (void)rebuildSegments:(NSUInteger)count {
	for (UIView *view in self.subviews)
		[view removeFromSuperview];
	[self.segmentButtons removeAllObjects];
	[self.dividers removeAllObjects];
	UIColor *shadowColour = [TGColourFromHex(0x0e284d) colorWithAlphaComponent:0.4f];
	for (NSUInteger index = 0; index < count; index++) {
		UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
		button.exclusiveTouch = YES;
		button.tag = (NSInteger)index;
		button.titleLabel.font = [UIFont boldSystemFontOfSize:12];
		[button setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
		[button setTitleColor:[UIColor whiteColor] forState:UIControlStateHighlighted];
		[button setTitleShadowColor:shadowColour forState:UIControlStateNormal];
		[button setTitleShadowColor:shadowColour forState:UIControlStateHighlighted];
		button.titleLabel.shadowOffset = CGSizeMake(0, -1);
		button.adjustsImageWhenDisabled = NO;
		button.adjustsImageWhenHighlighted = NO;
		[button addTarget:self action:@selector(segmentTapped:) forControlEvents:UIControlEventTouchUpInside];
		[self addSubview:button];
		[self.segmentButtons addObject:button];
		if (index + 1 < count) {
			UIView *divider = TGButtonGroupMakeDivider();
			[self addSubview:divider];
			[self.dividers addObject:divider];
		}
	}
}

- (void)updateSegments {
	NSUInteger count = self.segmentButtons.count;
	for (NSUInteger index = 0; index < count; index++) {
		UIButton *button = [self.segmentButtons objectAtIndex:index];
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
		BOOL selected = (NSInteger)index == self.selectedSegmentIndex;
		UIImage *shown = TGButtonGroupArt(selected ? highlightedName : normalName, leftCap);
		[button setBackgroundImage:shown forState:UIControlStateNormal];
		[button setBackgroundImage:shown forState:UIControlStateHighlighted];
	}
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
	return TGButtonGroupNaturalSize(self.segmentButtons.count);
}

- (void)layoutSubviews {
	[super layoutSubviews];
	CGSize size = self.bounds.size;
	NSUInteger count = self.segmentButtons.count;
	for (NSUInteger index = 0; index < count; index++) {
		UIButton *button = [self.segmentButtons objectAtIndex:index];
		button.frame = TGButtonGroupSegmentFrame(index, count, size);
		if (index + 1 < count) {
			UIView *divider = [self.dividers objectAtIndex:index];
			divider.frame = TGButtonGroupDividerFrame(index, count, size);
			for (UIView *layer in divider.subviews)
				layer.frame = divider.bounds;
		}
	}
}

@end
