#import "TGTableTopicColourSwatchCell.h"

#import "TGTableTopicColourSwatchData.h"
#import "TGHexColour.h"
#import "TGTheme.h"

static const CGFloat kTopicSwatchSide = 40.0f;
static const CGFloat kTopicSwatchSpacing = 6.0f;

@implementation TGTableTopicColourSwatchCell {
	NSMutableArray *_swatches;
	TGTableTopicColourSwatchData *_data;
}

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if (self) {
		self.selectionStyle = UITableViewCellSelectionStyleNone;
		_swatches = [NSMutableArray array];
	}
	return self;
}

- (void)configureWithSlotData:(id<TGTableSlotData>)slotData {
	_data = (TGTableTopicColourSwatchData *)slotData;
	for (UIView *view in [_swatches copy])
		[view removeFromSuperview];
	[_swatches removeAllObjects];

	NSArray *colours = _data.colours;
	for (NSInteger index = 0; index < (NSInteger)colours.count; index++) {
		UIButton *swatch = [UIButton buttonWithType:UIButtonTypeCustom];
		swatch.tag = index;
		swatch.adjustsImageWhenHighlighted = NO;
		swatch.backgroundColor = TGColourFromHex([colours[index] unsignedIntValue]);
		swatch.layer.cornerRadius = kTopicSwatchSide / 2.0f;
		swatch.layer.masksToBounds = YES;
		BOOL isSelected = index == _data.selectedIndex;
		swatch.layer.borderWidth = isSelected ? 2.0f : 0.0f;
		swatch.layer.borderColor = [[TGTheme shared] accentColour].CGColor;
		[swatch addTarget:self action:@selector(swatchTapped:) forControlEvents:UIControlEventTouchUpInside];
		[self.contentView addSubview:swatch];
		[_swatches addObject:swatch];
	}
	[self setNeedsLayout];
}

- (void)layoutSubviews {
	[super layoutSubviews];
	CGRect bounds = self.contentView.bounds;
	NSInteger count = (NSInteger)_swatches.count;
	CGFloat totalWidth = count * kTopicSwatchSide + (count > 0 ? (count - 1) * kTopicSwatchSpacing : 0);
	CGFloat startX = (CGFloat)(int)((bounds.size.width - totalWidth) / 2.0f);
	if (startX < 10)
		startX = 10;
	CGFloat y = (CGFloat)(int)((bounds.size.height - kTopicSwatchSide) / 2.0f);
	for (NSInteger index = 0; index < count; index++) {
		UIButton *swatch = _swatches[index];
		swatch.frame = CGRectMake(startX + index * (kTopicSwatchSide + kTopicSwatchSpacing), y, kTopicSwatchSide, kTopicSwatchSide);
	}
}

- (void)swatchTapped:(UIButton *)sender {
	if (_data.changed)
		_data.changed(sender.tag);
}

@end
