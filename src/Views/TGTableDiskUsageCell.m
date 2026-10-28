#import "TGTableDiskUsageCell.h"

#import "TGHexColour.h"
#import "TGTableDiskUsageData.h"
#import "TGTheme.h"

static const CGFloat kTGTableDiskUsageInset = 21;
static const CGFloat kTGTableDiskUsageBarHeight = 8;
static const CGFloat kTGTableDiskUsageMinimumBarWidth = 40;
static const CGFloat kTGTableDiskUsageMinimumFraction = 0.02f;

@interface TGTableDiskUsageCell ()

@property (nonatomic, strong) UIView *bar;
@property (nonatomic, strong) UIView *usedView;
@property (nonatomic, strong) UIView *telegramView;
@property (nonatomic, strong) TGTableDiskUsageData *usage;

@end

@implementation TGTableDiskUsageCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if (self) {
		self.selectionStyle = UITableViewCellSelectionStyleNone;
		self.backgroundColor = [UIColor clearColor];
		self.contentView.backgroundColor = [UIColor clearColor];
		_bar = [[UIView alloc] init];
		_bar.backgroundColor = TGColourFromHex(0xd7dce3);
		_bar.layer.cornerRadius = 4;
		_bar.clipsToBounds = YES;
		_usedView = [[UIView alloc] init];
		_usedView.backgroundColor = TGColourFromHex(0xa9b0bb);
		_telegramView = [[UIView alloc] init];
		_telegramView.backgroundColor = [[TGTheme shared] accentColour];
		[_bar addSubview:_usedView];
		[_bar addSubview:_telegramView];
		[self.contentView addSubview:_bar];
	}
	return self;
}

- (void)configureWithSlotData:(id<TGTableSlotData>)data {
	self.usage = (TGTableDiskUsageData *)data;
	[self setNeedsLayout];
}

- (void)layoutSubviews {
	[super layoutSubviews];
	CGFloat barWidth = self.bounds.size.width - 2 * kTGTableDiskUsageInset;
	if (barWidth < kTGTableDiskUsageMinimumBarWidth)
		barWidth = kTGTableDiskUsageMinimumBarWidth;
	self.bar.frame = CGRectMake(kTGTableDiskUsageInset, 0, barWidth, kTGTableDiskUsageBarHeight);

	long long total = self.usage.total;
	long long free = self.usage.free;
	self.bar.hidden = total <= 0 || free <= 0;
	if (self.bar.hidden)
		return;

	CGFloat usedFraction = (CGFloat)((double)(total - free) / (double)total);
	if (usedFraction > 1.0f)
		usedFraction = 1.0f;
	self.usedView.frame = CGRectMake(0, 0, barWidth * usedFraction, kTGTableDiskUsageBarHeight);

	NSNumber *telegramBytes = self.usage.telegramBytes;
	self.telegramView.hidden = telegramBytes == nil;
	if (!telegramBytes)
		return;
	long long mine = telegramBytes.longLongValue;
	if (mine > total - free)
		mine = total - free;
	if (mine < 0)
		mine = 0;
	CGFloat telegramFraction = (CGFloat)((double)mine / (double)total);
	if (telegramFraction > usedFraction)
		telegramFraction = usedFraction;
	if (mine > 0 && telegramFraction < kTGTableDiskUsageMinimumFraction)
		telegramFraction = kTGTableDiskUsageMinimumFraction;
	self.telegramView.frame = CGRectMake(0, 0, barWidth * telegramFraction, kTGTableDiskUsageBarHeight);
}

@end
