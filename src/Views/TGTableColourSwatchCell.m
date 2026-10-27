#import "TGTableColourSwatchCell.h"

#import "TGTableColourSwatchData.h"
#import "TGHexColour.h"
#import "TGTheme.h"

static const CGFloat kSwatchSide = 26.0f;
static const CGFloat kSwatchSpacing = 12.0f;
static const NSInteger kSwatchCount = 8;

@implementation TGTableColourSwatchCell {
	NSArray *_swatches;
	TGTableColourSwatchData *_data;
}

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if (self) {
		NSMutableArray *swatches = [NSMutableArray array];
		for (NSInteger index = 0; index < kSwatchCount; index++) {
			UIButton *swatch = [UIButton buttonWithType:UIButtonTypeCustom];
			swatch.tag = index;
			[swatch addTarget:self action:@selector(swatchTapped:) forControlEvents:UIControlEventTouchUpInside];
			[self.contentView addSubview:swatch];
			[swatches addObject:swatch];
		}
		_swatches = swatches;
	}
	return self;
}

- (void)configureWithSlotData:(id<TGTableSlotData>)slotData {
	_data = (TGTableColourSwatchData *)slotData;
	NSInteger selected = _data.selectedColourId;
	for (NSInteger index = 0; index < kSwatchCount; index++) {
		NSInteger colourId = index - 1;
		UIButton *swatch = _swatches[index];
		BOOL isSelected = colourId == selected;
		swatch.backgroundColor = colourId < 0
				? [UIColor clearColor]
				: TGColourFromHex([_data.colours[colourId] unsignedIntValue]);
		swatch.layer.cornerRadius = kSwatchSide / 2.0f;
		swatch.layer.masksToBounds = YES;
		swatch.layer.borderWidth = isSelected ? 2.5f : (colourId < 0 ? 1.5f : 0.0f);
		swatch.layer.borderColor = isSelected
				? [[TGTheme shared] accentColour].CGColor
				: [[TGTheme shared] cellDetailColour].CGColor;
	}
	[self setNeedsLayout];
}

- (void)layoutSubviews {
	[super layoutSubviews];
	CGRect bounds = self.contentView.bounds;
	CGFloat totalWidth = kSwatchCount * kSwatchSide + (kSwatchCount - 1) * kSwatchSpacing;
	CGFloat startX = (CGFloat)(int)((bounds.size.width - totalWidth) / 2.0f);
	CGFloat y = (CGFloat)(int)((bounds.size.height - kSwatchSide) / 2.0f);
	for (NSInteger index = 0; index < kSwatchCount; index++) {
		UIButton *swatch = _swatches[index];
		swatch.frame = CGRectMake(startX + index * (kSwatchSide + kSwatchSpacing), y, kSwatchSide, kSwatchSide);
	}
}

- (void)swatchTapped:(UIButton *)sender {
	if (_data.choose)
		_data.choose(sender.tag - 1);
}

@end
