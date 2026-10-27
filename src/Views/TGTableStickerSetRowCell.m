#import "TGTableStickerSetRowCell.h"

#import "TGHexColour.h"
#import "TGTableStickerSetRowData.h"
#import "TGTheme.h"

static const CGFloat kTGTableStickerCoverSide = 40.0f;
static const CGFloat kTGTableStickerInset = 15.0f;
static const CGFloat kTGTableStickerTextGap = 12.0f;
static const CGFloat kTGTableStickerButtonHeight = 43.0f;
static const CGFloat kTGTableStickerButtonWideWidth = 86.0f;
static const CGFloat kTGTableStickerButtonWidth = 70.0f;

@interface TGTableStickerSetRowCell ()

@property (nonatomic, strong) UIImageView *coverView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *countLabel;
@property (nonatomic, strong) UIButton *button;
@property (nonatomic, copy) dispatch_block_t buttonAction;
@property (nonatomic, assign) BOOL wideButton;

@end

@implementation TGTableStickerSetRowCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuseIdentifier];
	if (self) {
		_coverView = [[UIImageView alloc] init];
		_coverView.contentMode = UIViewContentModeScaleAspectFit;
		[self.contentView addSubview:_coverView];

		_titleLabel = [[UILabel alloc] init];
		_titleLabel.backgroundColor = [UIColor clearColor];
		_titleLabel.font = [UIFont systemFontOfSize:19];
		[self.contentView addSubview:_titleLabel];

		_countLabel = [[UILabel alloc] init];
		_countLabel.backgroundColor = [UIColor clearColor];
		_countLabel.font = [UIFont systemFontOfSize:13];
		[self.contentView addSubview:_countLabel];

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
	TGTableStickerSetRowData *row = (TGTableStickerSetRowData *)data;
	[[TGTheme shared] styleCell:self];

	self.coverView.image = row.cover;
	self.titleLabel.text = row.title;
	self.titleLabel.textColor = [[TGTheme shared] groupedTitleColour];
	self.countLabel.text = row.countText;
	self.countLabel.textColor = [[TGTheme shared] secondaryTextColour];

	BOOL hasButton = row.buttonTitle.length > 0;
	self.button.hidden = !hasButton;
	self.accessoryType = hasButton ? UITableViewCellAccessoryNone : UITableViewCellAccessoryDisclosureIndicator;
	self.buttonAction = row.buttonAction;
	self.button.enabled = row.buttonEnabled;
	[self.button setTitle:row.buttonTitle forState:UIControlStateNormal];
	[self.button setTitle:row.buttonTitle forState:UIControlStateDisabled];
	if (row.buttonEnabled) {
		[self.button setBackgroundImage:[self plateNamed:@"GroupedActionButtonGreen.png"] forState:UIControlStateNormal];
		[self.button setTitleShadowColor:TGColourFromHex(0x124606) forState:UIControlStateNormal];
	} else {
		[self.button setBackgroundImage:nil forState:UIControlStateNormal];
	}

	self.wideButton = row.buttonWide;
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
	CGFloat height = self.contentView.bounds.size.height;
	CGFloat buttonWidth = self.wideButton ? kTGTableStickerButtonWideWidth : kTGTableStickerButtonWidth;
	CGFloat buttonX = width - kTGTableStickerInset - buttonWidth;

	self.coverView.frame = CGRectMake(kTGTableStickerInset, (height - kTGTableStickerCoverSide) / 2,
		kTGTableStickerCoverSide, kTGTableStickerCoverSide);
	self.button.frame = CGRectMake(buttonX, (height - kTGTableStickerButtonHeight) / 2,
		buttonWidth, kTGTableStickerButtonHeight);

	CGFloat textX = kTGTableStickerInset + kTGTableStickerCoverSide + kTGTableStickerTextGap;
	CGFloat textRight = self.button.hidden ? width - kTGTableStickerInset : buttonX;
	CGFloat textWidth = MAX(0, textRight - kTGTableStickerTextGap - textX);
	self.titleLabel.frame = CGRectMake(textX, 7, textWidth, 22);
	self.countLabel.frame = CGRectMake(textX, 28, textWidth, 16);
}

@end
