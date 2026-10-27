#import "TGTableCategoryHeaderCell.h"

#import "TGTableCategoryHeaderData.h"

@interface TGTableCategoryHeaderCell ()

@property (nonatomic, strong) UIImageView *plateView;
@property (nonatomic, strong) UILabel *titleLabel;

@end

@implementation TGTableCategoryHeaderCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if (!self)
		return nil;

	self.backgroundColor = [UIColor clearColor];
	self.contentView.backgroundColor = [UIColor clearColor];

	_plateView = [[UIImageView alloc] init];
	_plateView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	[self.contentView addSubview:_plateView];

	_titleLabel = [[UILabel alloc] init];
	_titleLabel.font = [UIFont boldSystemFontOfSize:15];
	_titleLabel.backgroundColor = [UIColor clearColor];
	_titleLabel.textColor = [UIColor whiteColor];
	_titleLabel.shadowColor = [UIColor colorWithRed:0x88 / 255.0f green:0x92 / 255.0f blue:0x9c / 255.0f alpha:1.0f];
	_titleLabel.shadowOffset = CGSizeMake(0, -1);
	_titleLabel.numberOfLines = 1;
	[self.contentView addSubview:_titleLabel];

	return self;
}

- (void)configureWithSlotData:(id<TGTableSlotData>)slotData {
	TGTableCategoryHeaderData *data = (TGTableCategoryHeaderData *)slotData;
	self.plateView.image = [UIImage imageNamed:(data.first ? @"CategoryDividerFirst.png" : @"CategoryDivider.png")];
	self.titleLabel.text = data.title;
	[self setNeedsLayout];
}

- (void)layoutSubviews {
	[super layoutSubviews];

	self.plateView.frame = CGRectMake(0, -1, self.contentView.bounds.size.width, 26);
	CGSize titleSize = [self.titleLabel sizeThatFits:CGSizeMake(self.contentView.bounds.size.width, 25)];
	self.titleLabel.frame = CGRectMake(10, 1, titleSize.width, titleSize.height);
}

@end
