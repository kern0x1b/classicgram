#import "TGTableChartCell.h"

#import "TGProfileChartView.h"
#import "TGTableChartData.h"

@interface TGTableChartCell ()

@property (nonatomic, strong) TGProfileChartView *chartView;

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
	self.chartView.frame = self.contentView.bounds;
}

- (void)configureWithSlotData:(id<TGTableSlotData>)data {
	TGTableChartData *chart = (TGTableChartData *)data;
	self.chartView.points = chart.points;
	self.chartView.leftDate = chart.leftDate;
	self.chartView.rightDate = chart.rightDate;
}

@end
