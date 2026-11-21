#import "UGBarSlot.h"
#import "UGChipsStrip.h"
#import "UGTitledButton.h"

static const CGFloat kUGBarInset = 6;
static const CGFloat kUGBarButtonGap = 6;
static const CGFloat kUGBarButtonTop = 7;
static const CGFloat kUGBarButtonHeight = 30;
static const CGFloat kUGBarButtonRowHeight = 44;
static const CGFloat kUGBarChipHeight = 34;

static BOOL UGBarSameTitle(NSString *left, NSString *right) {
	return left == right || [left isEqualToString:right];
}

@implementation UGChipBarItem
@end

@implementation UGButtonBarItem
@end

@interface UGBarSlotData ()
@property (nonatomic, strong) NSMutableArray *mutableItems;
@end

@implementation UGBarSlotData

+ (instancetype)barWithHeight:(CGFloat)height {
	UGBarSlotData *data = [[self alloc] init];
	data->_height = height;
	data.mutableItems = [NSMutableArray array];
	return data;
}

- (NSArray *)items {
	return self.mutableItems;
}

- (UGChipBarItem *)addChips {
	UGChipBarItem *item = [[UGChipBarItem alloc] init];
	[self.mutableItems addObject:item];
	return item;
}

- (UGButtonBarItem *)addButton {
	UGButtonBarItem *item = [[UGButtonBarItem alloc] init];
	[self.mutableItems addObject:item];
	return item;
}

- (Class)slotCellClass {
	return [UGBarSlotCell class];
}

- (BOOL)isEqualToSlotData:(id<UGTableSlotData>)slotData {
	if (![slotData isKindOfClass:[UGBarSlotData class]])
		return NO;
	UGBarSlotData *other = slotData;
	if (self.height != other.height || self.items.count != other.items.count)
		return NO;
	for (NSUInteger index = 0; index < self.items.count; index++) {
		id item = [self.items objectAtIndex:index];
		id otherItem = [other.items objectAtIndex:index];
		if ([item isKindOfClass:[UGChipBarItem class]]) {
			if (![otherItem isKindOfClass:[UGChipBarItem class]])
				return NO;
			UGChipBarItem *chip = item;
			UGChipBarItem *otherChip = otherItem;
			if (chip.hidden != otherChip.hidden || chip.chips.count != otherChip.chips.count)
				return NO;
			for (NSUInteger i = 0; i < chip.chips.count; i++) {
				UGChip *left = [chip.chips objectAtIndex:i];
				UGChip *right = [otherChip.chips objectAtIndex:i];
				if (left.selected != right.selected || left.image != right.image || !UGBarSameTitle(left.title, right.title))
					return NO;
			}
		} else {
			if (![otherItem isKindOfClass:[UGButtonBarItem class]])
				return NO;
			UGButtonBarItem *button = item;
			UGButtonBarItem *otherButton = otherItem;
			if (button.hidden != otherButton.hidden || button.selected != otherButton.selected || !UGBarSameTitle(button.title, otherButton.title))
				return NO;
		}
	}
	return YES;
}

@end

@implementation UGBarSlotCell {
	UGBarSlotData *_data;
	NSMutableArray *_views;
}

- (id)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if (self) {
		self.selectionStyle = UITableViewCellSelectionStyleNone;
		self.backgroundColor = [UIColor clearColor];
		self.contentView.backgroundColor = [UIColor clearColor];
		_views = [NSMutableArray array];
	}
	return self;
}

- (void)prepareForReuse {
	[super prepareForReuse];
	for (UIView *view in _views)
		[view removeFromSuperview];
	[_views removeAllObjects];
}

- (void)configureWithSlotData:(id<UGTableSlotData>)slotData {
	for (UIView *view in _views)
		[view removeFromSuperview];
	[_views removeAllObjects];
	_data = (UGBarSlotData *)slotData;
	for (id item in _data.items) {
		if ([item isKindOfClass:[UGChipBarItem class]]) {
			UGChipBarItem *chip = item;
			UGChipsStrip *strip = [[UGChipsStrip alloc] initWithFrame:CGRectZero];
			strip.chips = chip.chips;
			strip.action = chip.action;
			strip.hidden = chip.hidden;
			[self.contentView addSubview:strip];
			[_views addObject:strip];
		} else if ([item isKindOfClass:[UGButtonBarItem class]]) {
			UGButtonBarItem *button = item;
			UGTitledButton *view = [UGTitledButton buttonWithTitle:button.title selected:button.selected];
			[view addTarget:self action:@selector(buttonTapped:) forControlEvents:UIControlEventTouchUpInside];
			view.hidden = button.hidden;
			[self.contentView addSubview:view];
			[_views addObject:view];
		}
	}
	[self setNeedsLayout];
}

- (void)buttonTapped:(UGTitledButton *)button {
	NSUInteger index = [_views indexOfObject:button];
	if (index == NSNotFound || index >= _data.items.count)
		return;
	id item = [_data.items objectAtIndex:index];
	if (![item isKindOfClass:[UGButtonBarItem class]])
		return;
	UGButtonBarItem *barButton = item;
	if (barButton.action)
		barButton.action();
	if (barButton.sheetAction)
		barButton.sheetAction(button);
}

- (NSUInteger)buttonCount {
	NSUInteger count = 0;
	for (id item in _data.items) {
		if ([item isKindOfClass:[UGButtonBarItem class]] && ![(UGButtonBarItem *)item hidden])
			count++;
	}
	return count;
}

- (void)layoutSubviews {
	[super layoutSubviews];
	CGFloat width = self.contentView.bounds.size.width;
	NSUInteger buttons = [self buttonCount];
	CGFloat buttonWidth = buttons > 1 ? (CGFloat)(int)((width - 2 * kUGBarInset - kUGBarButtonGap) / 2) : width - 2 * kUGBarInset;
	NSUInteger order = 0;
	CGFloat chipY = buttons > 0 ? kUGBarButtonRowHeight : 0;
	for (NSUInteger index = 0; index < _data.items.count; index++) {
		UIView *view = [_views objectAtIndex:index];
		id item = [_data.items objectAtIndex:index];
		if ([item isKindOfClass:[UGButtonBarItem class]]) {
			if (view.hidden)
				continue;
			view.frame = CGRectMake(kUGBarInset + order * (buttonWidth + kUGBarButtonGap), kUGBarButtonTop, buttonWidth, kUGBarButtonHeight);
			order++;
		} else {
			if (view.hidden)
				continue;
			view.frame = CGRectMake(0, chipY, width, kUGBarChipHeight);
			chipY += kUGBarChipHeight;
		}
	}
}

@end
