#import "TGTableRankedBarCell.h"
#import "TGEmojiLabel.h"

#import "TGEmoji.h"
#import "TGHexColour.h"
#import "TGIcons.h"
#import "TGProfileStyle.h"
#import "TGTableRankedBarData.h"
#import "TGTheme.h"

static const CGFloat kTGTableRankedBarAvatarSize = 40;
static const CGFloat kTGTableRankedBarTextX = 54;
static const CGFloat kTGTableRankedBarTextTrailing = 64;
static const CGFloat kTGTableRankedBarCountWidth = 54;
static const CGFloat kTGTableRankedBarBarTrailing = 70;
static const CGFloat kTGTableRankedBarBarHeight = 4;

@interface TGTableRankedBarCell ()

@property (nonatomic, strong) UIImageView *avatar;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UIView *bar;
@property (nonatomic, strong) UILabel *subtitleLabel;
@property (nonatomic, strong) UILabel *countLabel;
@property (nonatomic, assign) double fraction;

@end

@implementation TGTableRankedBarCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if (self) {
		[[TGTheme shared] styleCell:self];

		_avatar = [[UIImageView alloc] init];
		_avatar.layer.cornerRadius = 4;
		_avatar.clipsToBounds = YES;
		[self.contentView addSubview:_avatar];

		_nameLabel = [[TGEmojiLabel alloc] init];
		_nameLabel.backgroundColor = [UIColor clearColor];
		_nameLabel.font = [UIFont systemFontOfSize:17];
		[self.contentView addSubview:_nameLabel];

		_bar = [[UIView alloc] init];
		_bar.backgroundColor = TGColourFromHex(0x337acc);
		[self.contentView addSubview:_bar];

		_subtitleLabel = [[UILabel alloc] init];
		_subtitleLabel.backgroundColor = [UIColor clearColor];
		_subtitleLabel.font = [UIFont systemFontOfSize:13];
		_subtitleLabel.textColor = TGColourFromHex(0x888888);
		[self.contentView addSubview:_subtitleLabel];

		_countLabel = [[UILabel alloc] init];
		_countLabel.backgroundColor = [UIColor clearColor];
		_countLabel.textAlignment = NSTextAlignmentRight;
		_countLabel.font = [UIFont boldSystemFontOfSize:13];
		_countLabel.textColor = TGColourFromHex(0x356596);
		[self.contentView addSubview:_countLabel];
	}
	return self;
}

- (void)layoutSubviews {
	[super layoutSubviews];
	CGFloat width = self.contentView.bounds.size.width;
	CGFloat textWidth = width - kTGTableRankedBarTextX - kTGTableRankedBarTextTrailing;
	self.avatar.frame = CGRectMake(5, 4, kTGTableRankedBarAvatarSize, kTGTableRankedBarAvatarSize);
	self.nameLabel.frame = CGRectMake(kTGTableRankedBarTextX, 4, textWidth, 20);
	self.subtitleLabel.frame = CGRectMake(kTGTableRankedBarTextX, 30, textWidth, 16);
	self.countLabel.frame = CGRectMake(width - kTGTableRankedBarTextTrailing, 15, kTGTableRankedBarCountWidth, 18);
	CGFloat available = width - kTGTableRankedBarTextX - kTGTableRankedBarBarTrailing;
	CGFloat barWidth = self.fraction > 0 ? MAX(floor(available * self.fraction), 2) : 0;
	self.bar.frame = CGRectMake(kTGTableRankedBarTextX, 25, barWidth, kTGTableRankedBarBarHeight);
}

- (void)configureWithSlotData:(id<TGTableSlotData>)data {
	TGTableRankedBarData *ranked = (TGTableRankedBarData *)data;
	self.nameLabel.text = ranked.name;
	self.nameLabel.textColor = [[TGTheme shared] primaryTextColour];
	self.subtitleLabel.text = ranked.subtitle;
	self.countLabel.text = ranked.count;
	self.avatar.image = [TGIcons avatarWithInitials:TGProfileInitial(ranked.name)
											   size:kTGTableRankedBarAvatarSize
										   colourId:ranked.userId];
	self.fraction = ranked.fraction;
	[self setNeedsLayout];
}

@end
