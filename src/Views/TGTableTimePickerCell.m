#import "TGTableTimePickerCell.h"

#import "TGTableTimePickerData.h"

static NSInteger TGTableTimePickerMinuteOfDate(NSDate *date) {
	NSCalendar *calendar = [NSCalendar currentCalendar];
	calendar.timeZone = [NSTimeZone timeZoneWithAbbreviation:@"UTC"];
	NSDateComponents *components = [calendar components:NSCalendarUnitHour | NSCalendarUnitMinute fromDate:date];
	return components.hour * 60 + components.minute;
}

@interface TGTableTimePickerCell ()

@property (nonatomic, strong) UIDatePicker *picker;
@property (nonatomic, strong) TGTableTimePickerData *data;

@end

@implementation TGTableTimePickerCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if (self) {
		_picker = [[UIDatePicker alloc] init];
		_picker.datePickerMode = UIDatePickerModeTime;
		_picker.minuteInterval = 5;
		_picker.timeZone = [NSTimeZone timeZoneWithAbbreviation:@"UTC"];
		[_picker addTarget:self action:@selector(pickerChanged:) forControlEvents:UIControlEventValueChanged];
		[self.contentView addSubview:_picker];
	}
	return self;
}

- (void)layoutSubviews {
	[super layoutSubviews];
	self.picker.frame = self.contentView.bounds;
}

- (void)configureWithSlotData:(id<TGTableSlotData>)data {
	self.data = (TGTableTimePickerData *)data;
	NSDate *epoch = [NSDate dateWithTimeIntervalSince1970:0];
	self.picker.date = [epoch dateByAddingTimeInterval:self.data.minute * 60];
}

- (void)pickerChanged:(UIDatePicker *)picker {
	if (self.data.changed)
		self.data.changed(TGTableTimePickerMinuteOfDate(picker.date));
}

@end
