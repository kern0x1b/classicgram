#import "TGTableCallSummaryCell.h"
#import "TGEmojiLabel.h"

#import "TGEmoji.h"
#import "TGLocalization.h"
#import "TGTableCallSummaryData.h"
#import "TGTheme.h"

static const CGFloat kTGTableCallSummaryDotSize = 8;
static const CGFloat kTGTableCallSummaryDotX = 16;
static const CGFloat kTGTableCallSummaryDotY = 46;
static const CGFloat kTGTableCallSummaryTitleX = 16;
static const CGFloat kTGTableCallSummaryTitleY = 14;
static const CGFloat kTGTableCallSummaryTitleHeight = 24;
static const CGFloat kTGTableCallSummaryStatusX = 30;
static const CGFloat kTGTableCallSummaryStatusY = 42;
static const CGFloat kTGTableCallSummaryStatusHeight = 18;

@interface TGTableCallSummaryCell ()

@property (nonatomic, strong) UIView *liveDot;
@property (nonatomic, strong) TGEmojiLabel *titleLabel;
@property (nonatomic, strong) UILabel *statusLabel;

@end

@implementation TGTableCallSummaryCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if (self) {
		self.selectionStyle = UITableViewCellSelectionStyleNone;
		self.backgroundColor = [UIColor clearColor];
		self.contentView.backgroundColor = [UIColor clearColor];

		_liveDot = [[UIView alloc] init];
		_liveDot.layer.cornerRadius = kTGTableCallSummaryDotSize / 2;
		_liveDot.backgroundColor = [[TGTheme shared] onlineColour];

		_titleLabel = [[TGEmojiLabel alloc] init];
		_titleLabel.backgroundColor = [UIColor clearColor];
		_titleLabel.font = [UIFont boldSystemFontOfSize:20];
		_titleLabel.textColor = [[TGTheme shared] groupedTitleColour];

		_statusLabel = [[UILabel alloc] init];
		_statusLabel.backgroundColor = [UIColor clearColor];
		_statusLabel.font = [UIFont systemFontOfSize:14];
		_statusLabel.textColor = [[TGTheme shared] secondaryTextColour];

		[self.contentView addSubview:_liveDot];
		[self.contentView addSubview:_titleLabel];
		[self.contentView addSubview:_statusLabel];
	}
	return self;
}

- (void)configureWithSlotData:(id<TGTableSlotData>)data {
	TGTableCallSummaryData *summary = (TGTableCallSummaryData *)data;
	self.titleLabel.text = summary.title;
	self.statusLabel.text = summary.status;
	self.liveDot.hidden = !summary.live;
	[self setNeedsLayout];
}

- (void)layoutSubviews {
	[super layoutSubviews];
	CGFloat width = self.contentView.bounds.size.width - kTGTableCallSummaryTitleX * 2;
	BOOL rtl = TGLocalizedIsRTL();
	CGFloat titleX = rtl ? self.contentView.bounds.size.width - kTGTableCallSummaryTitleX - width : kTGTableCallSummaryTitleX;
	CGFloat statusX = rtl ? self.contentView.bounds.size.width - kTGTableCallSummaryStatusX - (width - 14) : kTGTableCallSummaryStatusX;
	CGFloat dotX = rtl ? self.contentView.bounds.size.width - kTGTableCallSummaryDotX - kTGTableCallSummaryDotSize : kTGTableCallSummaryDotX;
	self.titleLabel.frame = CGRectMake(titleX, kTGTableCallSummaryTitleY, width, kTGTableCallSummaryTitleHeight);
	self.statusLabel.frame = CGRectMake(statusX, kTGTableCallSummaryStatusY, width - 14, kTGTableCallSummaryStatusHeight);
	self.liveDot.frame = CGRectMake(dotX, kTGTableCallSummaryDotY, kTGTableCallSummaryDotSize, kTGTableCallSummaryDotSize);
	NSTextAlignment alignment = rtl ? NSTextAlignmentRight : NSTextAlignmentLeft;
	self.titleLabel.textAlignment = alignment;
	self.statusLabel.textAlignment = alignment;
}

@end
