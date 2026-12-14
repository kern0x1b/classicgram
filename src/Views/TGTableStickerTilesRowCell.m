#import "TGTableStickerTilesRowCell.h"

#import "TGTableStickerTilesRowData.h"
#import "TGTheme.h"

static const CGFloat kTGTableStickerTileSide = 72.0f;
static const CGFloat kTGTableStickerTileGap = 4.0f;
static const CGFloat kTGTableStickerTileInset = 2.0f;
static const CGFloat kTGTableStickerTileTop = 3.0f;

@interface TGTableStickerTilesRowCell ()

@property (nonatomic, strong) NSMutableArray *tileButtons;
@property (nonatomic, strong) NSMutableArray *tileActions;

@end

@implementation TGTableStickerTilesRowCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuseIdentifier];
	if (self) {
		self.selectionStyle = UITableViewCellSelectionStyleNone;
		self.backgroundColor = [UIColor whiteColor];
		_tileButtons = [NSMutableArray array];
		_tileActions = [NSMutableArray array];
	}
	return self;
}

- (UIButton *)tileButtonAtIndex:(NSInteger)index {
	while ((NSInteger)self.tileButtons.count <= index) {
		NSInteger tag = (NSInteger)self.tileButtons.count;
		UIButton *tile = [UIButton buttonWithType:UIButtonTypeCustom];
		tile.backgroundColor = [UIColor clearColor];
		tile.titleLabel.font = [UIFont systemFontOfSize:34];
		tile.imageView.contentMode = UIViewContentModeScaleAspectFit;
		tile.tag = tag;
		[tile addTarget:self action:@selector(tileTapped:) forControlEvents:UIControlEventTouchUpInside];
		[self.contentView addSubview:tile];
		[self.tileButtons addObject:tile];
	}
	UIButton *tile = self.tileButtons[index];
	tile.hidden = NO;
	return tile;
}

- (void)configureWithSlotData:(id<TGTableSlotData>)data {
	TGTableStickerTilesRowData *row = (TGTableStickerTilesRowData *)data;
	[[TGTheme shared] styleCell:self];
	self.backgroundColor = [UIColor whiteColor];
	if ([self respondsToSelector:@selector(setSeparatorInset:)])
		self.separatorInset = UIEdgeInsetsMake(0, CGRectGetWidth(self.bounds), 0, 0);

	[self.tileActions removeAllObjects];
	NSInteger placed = 0;
	for (TGTableStickerTileItem *item in row.tiles) {
		UIButton *tile = [self tileButtonAtIndex:placed];
		if (item.image) {
			[tile setTitle:@"" forState:UIControlStateNormal];
			[tile setImage:item.image forState:UIControlStateNormal];
		} else {
			[tile setImage:nil forState:UIControlStateNormal];
			[tile setTitle:item.emoji forState:UIControlStateNormal];
		}
		[self.tileActions addObject:(item.action ? (id)item.action : (id)[NSNull null])];
		placed++;
	}

	for (NSInteger i = placed; i < (NSInteger)self.tileButtons.count; i++) {
		UIButton *tile = self.tileButtons[i];
		tile.hidden = YES;
		[tile setImage:nil forState:UIControlStateNormal];
		[tile setTitle:@"" forState:UIControlStateNormal];
	}

	[self setNeedsLayout];
}

- (void)tileTapped:(UIButton *)tile {
	id action = tile.tag < (NSInteger)self.tileActions.count ? self.tileActions[tile.tag] : nil;
	if (![action isKindOfClass:[NSNull class]] && action)
		((void (^)(CGRect))action)([tile convertRect:tile.bounds toView:nil]);
}

- (void)layoutSubviews {
	[super layoutSubviews];
	NSInteger column = 0;
	for (UIButton *tile in self.tileButtons) {
		if (tile.hidden)
			continue;
		tile.frame = CGRectMake(kTGTableStickerTileInset + column * (kTGTableStickerTileSide + kTGTableStickerTileGap),
			kTGTableStickerTileTop, kTGTableStickerTileSide, kTGTableStickerTileSide);
		column++;
	}
}

@end
