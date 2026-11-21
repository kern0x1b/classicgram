#import "UGChipsStrip.h"
#import "UGTableKit.h"

static const CGFloat kUGChipStripInset = 6;
static const CGFloat kUGChipStripGap = 6;
static const CGFloat kUGChipStripHeight = 34;
static const CGFloat kUGChipHeight = 28;
static const CGFloat kUGChipTop = 2;
static const CGFloat kUGChipIconWidth = 20;
static const CGFloat kUGChipTitlePadding = 22;

@implementation UGChip

+ (instancetype)chipWithTitle:(NSString *)title image:(UIImage *)image selected:(BOOL)selected {
	UGChip *chip = [[self alloc] init];
	chip->_title = [title copy];
	chip->_image = image;
	chip->_selected = selected;
	return chip;
}

@end

@implementation UGChipsStrip {
	NSMutableArray *_buttons;
}

- (id)initWithFrame:(CGRect)frame {
	self = [super initWithFrame:frame];
	if (self) {
		self.backgroundColor = [UIColor clearColor];
		self.showsHorizontalScrollIndicator = NO;
		self.showsVerticalScrollIndicator = NO;
		_buttons = [NSMutableArray array];
	}
	return self;
}

- (void)setChips:(NSArray *)chips {
	_chips = [chips copy];
	for (UIView *button in _buttons)
		[button removeFromSuperview];
	[_buttons removeAllObjects];
	for (NSUInteger index = 0; index < _chips.count; index++) {
		UGChip *chip = [_chips objectAtIndex:index];
		UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
		button.tag = (NSInteger)index;
		button.titleLabel.font = [UIFont boldSystemFontOfSize:12];
		[button setTitle:chip.title forState:UIControlStateNormal];
		if (chip.image)
			[button setImage:chip.image forState:UIControlStateNormal];
		[[UGTableKit environment] styleScopeButton:button selected:chip.selected];
		[button addTarget:self action:@selector(chipTapped:) forControlEvents:UIControlEventTouchUpInside];
		[self addSubview:button];
		[_buttons addObject:button];
	}
	[self setNeedsLayout];
}

- (void)chipTapped:(UIButton *)button {
	if (self.action)
		self.action(button.tag);
}

- (void)layoutSubviews {
	[super layoutSubviews];
	CGFloat x = kUGChipStripInset;
	for (NSUInteger index = 0; index < _buttons.count; index++) {
		UIButton *button = [_buttons objectAtIndex:index];
		UGChip *chip = [_chips objectAtIndex:index];
		CGFloat icon = chip.image ? kUGChipIconWidth : 0;
		CGFloat width = (CGFloat)(int)[chip.title sizeWithFont:button.titleLabel.font].width + kUGChipTitlePadding + icon;
		button.frame = CGRectMake(x, kUGChipTop, width, kUGChipHeight);
		x += width + kUGChipStripGap;
	}
	self.contentSize = CGSizeMake(x, kUGChipStripHeight);
}

@end
