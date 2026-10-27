#import "TGTableBadgeRowCell.h"

#import "TGHexColour.h"
#import "TGTableBadgeRowData.h"
#import "TGTheme.h"

static const CGFloat kTGTableBadgeTextLeft = 15.0f;
static const CGFloat kTGTableBadgeTitleTop = 6.0f;
static const CGFloat kTGTableBadgeTitleHeight = 20.0f;
static const CGFloat kTGTableBadgeRowTop = 28.0f;
static const CGFloat kTGTableBadgeRowHeight = 16.0f;
static const CGFloat kTGTableBadgeInsetH = 5.0f;
static const CGFloat kTGTableBadgeGap = 5.0f;
static const CGFloat kTGTableBadgeRightMargin = 10.0f;

@interface TGTableBadgeRowCell ()

@property (nonatomic, strong) UIView *badgeBackground;
@property (nonatomic, strong) UILabel *badgeLabel;
@property (nonatomic, strong) UILabel *detailLabel;

@end

@implementation TGTableBadgeRowCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuseIdentifier];
	if (self) {
		self.textLabel.font = [UIFont systemFontOfSize:16];

		_badgeBackground = [[UIView alloc] init];
		_badgeBackground.layer.cornerRadius = 5;
		_badgeBackground.layer.masksToBounds = YES;
		[self.contentView addSubview:_badgeBackground];

		_badgeLabel = [[UILabel alloc] init];
		_badgeLabel.backgroundColor = [UIColor clearColor];
		_badgeLabel.font = [UIFont systemFontOfSize:13];
		_badgeLabel.textAlignment = NSTextAlignmentCenter;
		_badgeLabel.textColor = [UIColor whiteColor];
		[_badgeBackground addSubview:_badgeLabel];

		_detailLabel = [[UILabel alloc] init];
		_detailLabel.backgroundColor = [UIColor clearColor];
		_detailLabel.font = [UIFont systemFontOfSize:13];
		[self.contentView addSubview:_detailLabel];
	}
	return self;
}

- (void)configureWithSlotData:(id<TGTableSlotData>)data {
	TGTableBadgeRowData *row = (TGTableBadgeRowData *)data;
	[[TGTheme shared] styleCell:self];

	self.textLabel.text = row.title;
	self.textLabel.font = [UIFont systemFontOfSize:16];
	self.textLabel.textColor = row.destructive
		? [[TGTheme shared] groupedDestructiveColour]
		: [[TGTheme shared] primaryTextColour];

	self.badgeLabel.text = row.badge;
	self.badgeBackground.backgroundColor = [[TGTheme shared] groupedActionColour];

	self.detailLabel.text = row.detail;
	self.detailLabel.textColor = TGColourFromHex(0x888888);

	[self setNeedsLayout];
}

- (void)layoutSubviews {
	[super layoutSubviews];

	CGFloat width = self.contentView.bounds.size.width;

	self.textLabel.frame = CGRectMake(kTGTableBadgeTextLeft, kTGTableBadgeTitleTop,
		MAX(0, width - kTGTableBadgeTextLeft - kTGTableBadgeRightMargin), kTGTableBadgeTitleHeight);

	CGSize badgeTextSize = [self.badgeLabel.text sizeWithFont:self.badgeLabel.font];
	CGFloat badgeWidth = badgeTextSize.width + kTGTableBadgeInsetH * 2;
	self.badgeBackground.frame = CGRectMake(kTGTableBadgeTextLeft, kTGTableBadgeRowTop,
		badgeWidth, kTGTableBadgeRowHeight);
	self.badgeLabel.frame = self.badgeBackground.bounds;

	CGFloat detailX = kTGTableBadgeTextLeft + badgeWidth + kTGTableBadgeGap;
	self.detailLabel.frame = CGRectMake(detailX, kTGTableBadgeRowTop,
		MAX(0, width - detailX - kTGTableBadgeRightMargin), kTGTableBadgeRowHeight);
}

@end
