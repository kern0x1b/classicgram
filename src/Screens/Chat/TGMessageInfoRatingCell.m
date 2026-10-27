#import "TGMessageInfoRatingCell.h"
#import "TGMessageInfoRatingData.h"
#import "TGTheme.h"

static const CGFloat kRatingButtonSide = 32.0f;
static const CGFloat kRatingButtonGap = 8.0f;

@implementation TGMessageInfoRatingCell {
	TGMessageInfoRatingData *_data;
	UIButton *_good;
	UIButton *_bad;
}

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuseIdentifier];
	if (self) {
		[[TGTheme shared] styleCell:self];
		self.textLabel.font = [UIFont systemFontOfSize:15];
		self.textLabel.numberOfLines = 0;

		UIView *container = [[UIView alloc] initWithFrame:CGRectMake(0, 0, kRatingButtonSide * 2 + kRatingButtonGap, kRatingButtonSide)];
		_good = [UIButton buttonWithType:UIButtonTypeCustom];
		_good.frame = CGRectMake(0, 0, kRatingButtonSide, kRatingButtonSide);
		[_good setTitle:@"\U0001F44D" forState:UIControlStateNormal];
		_good.titleLabel.font = [UIFont systemFontOfSize:20];
		[_good addTarget:self action:@selector(goodTapped) forControlEvents:UIControlEventTouchUpInside];
		_bad = [UIButton buttonWithType:UIButtonTypeCustom];
		_bad.frame = CGRectMake(kRatingButtonSide + kRatingButtonGap, 0, kRatingButtonSide, kRatingButtonSide);
		[_bad setTitle:@"\U0001F44E" forState:UIControlStateNormal];
		_bad.titleLabel.font = [UIFont systemFontOfSize:20];
		[_bad addTarget:self action:@selector(badTapped) forControlEvents:UIControlEventTouchUpInside];
		[container addSubview:_good];
		[container addSubview:_bad];
		self.accessoryView = container;
	}
	return self;
}

- (void)configureWithSlotData:(id<TGTableSlotData>)data {
	_data = (TGMessageInfoRatingData *)data;
	self.textLabel.text = _data.title;
}

- (void)goodTapped {
	if (_data.good)
		_data.good();
}

- (void)badTapped {
	if (_data.bad)
		_data.bad();
}

@end
