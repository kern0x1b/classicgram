#import "TGSearchFilterCell.h"

#import "TGSearchFilterData.h"

@implementation TGSearchFilterCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if (!self)
		return nil;

	self.backgroundColor = [UIColor clearColor];
	self.contentView.backgroundColor = [UIColor clearColor];
	self.selectionStyle = UITableViewCellSelectionStyleNone;
	return self;
}

- (void)configureWithSlotData:(id<TGTableSlotData>)slotData {
	TGSearchFilterData *data = (TGSearchFilterData *)slotData;
	UIView *strip = data.strip;
	strip.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	strip.frame = CGRectMake(0, 0, self.contentView.bounds.size.width, data.height);
	[self.contentView addSubview:strip];
}

@end
