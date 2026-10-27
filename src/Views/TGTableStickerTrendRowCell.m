#import "TGTableStickerTrendRowCell.h"

#import "TGHexColour.h"
#import "TGTableStickerTrendRowData.h"
#import "TGTheme.h"

static const NSInteger kTGTableStickerTrendCoverCount = 5;
static const CGFloat kTGTableStickerTrendCoverSide = 34.0f;
static const CGFloat kTGTableStickerTrendCoverGap = 14.0f;
static const CGFloat kTGTableStickerTrendInset = 10.0f;
static const CGFloat kTGTableStickerTrendButtonWidth = 70.0f;
static const CGFloat kTGTableStickerTrendButtonHeight = 43.0f;

@interface TGTableStickerTrendRowCell ()

@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *countLabel;
@property (nonatomic, strong) NSArray *coverViews;
@property (nonatomic, strong) UIButton *button;
@property (nonatomic, copy) dispatch_block_t buttonAction;

@end

@implementation TGTableStickerTrendRowCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuseIdentifier];
	if (self) {
		self.selectionStyle = UITableViewCellSelectionStyleNone;

		_titleLabel = [[UILabel alloc] init];
		_titleLabel.backgroundColor = [UIColor clearColor];
		_titleLabel.font = [UIFont systemFontOfSize:17];
		[self.contentView addSubview:_titleLabel];

		_countLabel = [[UILabel alloc] init];
		_countLabel.backgroundColor = [UIColor clearColor];
		_countLabel.font = [UIFont systemFontOfSize:13];
		[self.contentView addSubview:_countLabel];

		NSMutableArray *views = [NSMutableArray array];
		for (NSInteger i = 0; i < kTGTableStickerTrendCoverCount; i++) {
			UIImageView *cover = [[UIImageView alloc] init];
			cover.contentMode = UIViewContentModeScaleAspectFit;
			[self.contentView addSubview:cover];
			[views addObject:cover];
		}
		_coverViews = views;

		_button = [UIButton buttonWithType:UIButtonTypeCustom];
		_button.titleLabel.font = [UIFont boldSystemFontOfSize:14];
		_button.titleLabel.shadowOffset = CGSizeMake(0, -1);
		[_button setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
		[_button setTitleColor:TGColourFromHex(0x8b97a5) forState:UIControlStateDisabled];
		[_button addTarget:self action:@selector(buttonTapped) forControlEvents:UIControlEventTouchUpInside];
		[self.contentView addSubview:_button];
	}
	return self;
}

- (void)configureWithSlotData:(id<TGTableSlotData>)data {
	TGTableStickerTrendRowData *row = (TGTableStickerTrendRowData *)data;
	[[TGTheme shared] styleCell:self];

	self.titleLabel.text = row.title;
	self.titleLabel.textColor = [[TGTheme shared] primaryTextColour];
	self.countLabel.text = row.countText;
	self.countLabel.textColor = [[TGTheme shared] secondaryTextColour];

	NSInteger index = 0;
	for (UIImageView *view in self.coverViews) {
		id cover = index < (NSInteger)row.covers.count ? row.covers[index] : nil;
		view.image = [cover isKindOfClass:[UIImage class]] ? cover : nil;
		index++;
	}

	self.buttonAction = row.buttonAction;
	self.button.enabled = row.buttonEnabled;
	[self.button setTitle:row.buttonTitle forState:UIControlStateNormal];
	[self.button setTitle:row.buttonTitle forState:UIControlStateDisabled];
	[self.button setBackgroundImage:(row.buttonEnabled ? [self plateNamed:@"GroupedActionButtonGreen.png"] : nil)
						   forState:UIControlStateNormal];
	[self setNeedsLayout];
}

- (UIImage *)plateNamed:(NSString *)name {
	UIImage *raw = [UIImage imageNamed:name];
	if (!raw)
		return nil;
	return [raw stretchableImageWithLeftCapWidth:(int)(raw.size.width / 2) topCapHeight:0];
}

- (void)buttonTapped {
	if (self.buttonAction)
		self.buttonAction();
}

- (void)layoutSubviews {
	[super layoutSubviews];
	CGFloat width = self.contentView.bounds.size.width;

	self.button.frame = CGRectMake(width - kTGTableStickerTrendButtonWidth - 10, 7,
		kTGTableStickerTrendButtonWidth, kTGTableStickerTrendButtonHeight);
	self.titleLabel.frame = CGRectMake(kTGTableStickerTrendInset, 6, MAX(0, width - 100), 20);
	self.countLabel.frame = CGRectMake(kTGTableStickerTrendInset, 24, MAX(0, width - 100), 16);

	NSInteger index = 0;
	for (UIImageView *cover in self.coverViews) {
		cover.frame = CGRectMake(kTGTableStickerTrendInset + index * (kTGTableStickerTrendCoverSide + kTGTableStickerTrendCoverGap),
			40, kTGTableStickerTrendCoverSide, kTGTableStickerTrendCoverSide);
		index++;
	}
}

@end
