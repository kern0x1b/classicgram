#import "TGTableChartCell.h"

#import "TGProfileChartView.h"
#import "TGTableChartData.h"

@interface TGTableChartCell ()

@property (nonatomic, strong) TGProfileChartView *chartView;
@property (nonatomic, assign) CGFloat inset;

@end

@implementation TGTableChartCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if (self) {
		_chartView = [[TGProfileChartView alloc] init];
		[self.contentView addSubview:_chartView];
	}
	return self;
}

- (void)layoutSubviews {
	[super layoutSubviews];
	CGRect bounds = self.contentView.bounds;
	self.chartView.frame = CGRectMake(bounds.origin.x + self.inset, bounds.origin.y,
		bounds.size.width - 2.0f * self.inset, bounds.size.height);
}

- (void)configureWithSlotData:(id<TGTableSlotData>)data {
	TGTableChartData *chart = (TGTableChartData *)data;
	self.inset = chart.inset;
	self.chartView.points = chart.points;
	self.chartView.leftDate = chart.leftDate;
	self.chartView.rightDate = chart.rightDate;
	[self setNeedsLayout];
}

@end
