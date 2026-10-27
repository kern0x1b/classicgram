#import "TGTableCategoryHeaderCell.h"

#import "TGHexColour.h"
#import "TGTableCategoryHeaderData.h"

@interface TGTableCategoryHeaderCell ()

@property (nonatomic, strong) UIImageView *plateView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, assign) BOOL quiet;
@property (nonatomic, strong) UIButton *actionButton;
@property (nonatomic, copy) dispatch_block_t actionBlock;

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

	_actionButton = [UIButton buttonWithType:UIButtonTypeCustom];
	_actionButton.titleLabel.font = [UIFont boldSystemFontOfSize:13];
	_actionButton.contentHorizontalAlignment = UIControlContentHorizontalAlignmentRight;
	_actionButton.hidden = YES;
	[_actionButton addTarget:self action:@selector(actionTapped) forControlEvents:UIControlEventTouchUpInside];
	[self.contentView addSubview:_actionButton];

	return self;
}

- (void)actionTapped {
	if (self.actionBlock)
		self.actionBlock();
}

- (void)configureWithSlotData:(id<TGTableSlotData>)slotData {
	TGTableCategoryHeaderData *data = (TGTableCategoryHeaderData *)slotData;
	self.quiet = data.quiet;
	self.actionBlock = data.actionBlock;
	self.actionButton.hidden = !data.actionTitle.length;
	[self.actionButton setTitle:data.actionTitle forState:UIControlStateNormal];
	[self.actionButton setTitleColor:(data.quiet ? TGColourFromHex(0x697487) : [UIColor whiteColor])
							forState:UIControlStateNormal];
	self.plateView.image = [UIImage imageNamed:(data.first ? @"CategoryDividerFirst.png" : @"CategoryDivider.png")];
	self.titleLabel.text = data.title;
	if (data.quiet) {
		self.contentView.backgroundColor = TGColourFromHex(0xe4e9f0);
		self.titleLabel.font = [UIFont boldSystemFontOfSize:13];
		self.titleLabel.textColor = TGColourFromHex(0x697487);
		self.titleLabel.shadowColor = [UIColor colorWithWhite:1.0f alpha:0.3f];
		self.titleLabel.shadowOffset = CGSizeMake(0, 1);
	} else {
		self.contentView.backgroundColor = [UIColor clearColor];
		self.titleLabel.font = [UIFont boldSystemFontOfSize:15];
		self.titleLabel.textColor = [UIColor whiteColor];
		self.titleLabel.shadowColor = [UIColor colorWithRed:0x88 / 255.0f green:0x92 / 255.0f blue:0x9c / 255.0f alpha:1.0f];
		self.titleLabel.shadowOffset = CGSizeMake(0, -1);
	}
	[self setNeedsLayout];
}

- (void)layoutSubviews {
	[super layoutSubviews];

	CGFloat width = self.contentView.bounds.size.width;
	self.plateView.frame = CGRectMake(0, -1, width, 26);
	self.actionButton.frame = CGRectMake(width - 90, 0, 80, self.contentView.bounds.size.height);
	if (self.quiet) {
		CGFloat retinaPixel = ([UIScreen mainScreen].scale > 1.0f) ? 0.5f : 0.0f;
		self.titleLabel.frame = CGRectMake(10, 4 + retinaPixel, width - 20, 18);
		return;
	}
	CGSize titleSize = [self.titleLabel sizeThatFits:CGSizeMake(width, 25)];
	self.titleLabel.frame = CGRectMake(10, 1, titleSize.width, titleSize.height);
}

@end
