#import "TGTableHostedViewCell.h"

#import "TGTableHostedViewData.h"

@implementation TGTableHostedViewCell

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
	TGTableHostedViewData *data = (TGTableHostedViewData *)slotData;
	UIView *hosted = data.hostedView;
	hosted.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	hosted.frame = CGRectMake(0, 0, self.contentView.bounds.size.width, data.height);
	[self.contentView addSubview:hosted];
}

@end
