#import "TGLoginNoticeCell.h"
#import "TGLoginNoticeData.h"

@interface TGLoginNoticeCell ()

@property (nonatomic, strong) UILabel *label;

@end

@implementation TGLoginNoticeCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if (self) {
		self.selectionStyle = UITableViewCellSelectionStyleNone;
		self.backgroundColor = [UIColor clearColor];
		_label = [[UILabel alloc] initWithFrame:CGRectZero];
		_label.font = [UIFont systemFontOfSize:14];
		_label.textColor = [UIColor colorWithRed:0x6d / 255.0f green:0x6d / 255.0f blue:0x72 / 255.0f alpha:1.0f];
		_label.backgroundColor = [UIColor clearColor];
		_label.textAlignment = NSTextAlignmentCenter;
		_label.lineBreakMode = NSLineBreakByWordWrapping;
		_label.numberOfLines = 0;
		[self.contentView addSubview:_label];
	}
	return self;
}

- (void)layoutSubviews {
	[super layoutSubviews];
	CGRect bounds = self.contentView.bounds;
	self.label.frame = CGRectMake(15, 0, bounds.size.width - 30, bounds.size.height);
}

- (void)configureWithSlotData:(id<TGTableSlotData>)data {
	self.label.text = ((TGLoginNoticeData *)data).text;
}

@end
