#import "TGCountryPickerRowCell.h"
#import "TGCountryPickerRowData.h"
#import "TGHexColour.h"

@interface TGCountryPickerRowCell ()

@property (nonatomic, strong) UILabel *countryTitleLabel;
@property (nonatomic, strong) UILabel *countryCodeLabel;
@property (nonatomic, assign) BOOL reservesIndex;

@end

@implementation TGCountryPickerRowCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if (self) {
		UIColor *background = [UIColor whiteColor];

		_countryTitleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
		_countryTitleLabel.autoresizingMask = UIViewAutoresizingFlexibleWidth;
		_countryTitleLabel.font = [UIFont boldSystemFontOfSize:17];
		_countryTitleLabel.backgroundColor = background;
		_countryTitleLabel.textColor = [UIColor blackColor];
		_countryTitleLabel.highlightedTextColor = [UIColor whiteColor];
		[self.contentView addSubview:_countryTitleLabel];

		_countryCodeLabel = [[UILabel alloc] initWithFrame:CGRectZero];
		_countryCodeLabel.textAlignment = NSTextAlignmentRight;
		_countryCodeLabel.contentMode = UIViewContentModeRight;
		_countryCodeLabel.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
		_countryCodeLabel.font = [UIFont boldSystemFontOfSize:17];
		_countryCodeLabel.backgroundColor = background;
		_countryCodeLabel.textColor = TGColourFromHex(0x516691);
		_countryCodeLabel.highlightedTextColor = [UIColor whiteColor];
		[self.contentView addSubview:_countryCodeLabel];
	}
	return self;
}

- (void)configureWithSlotData:(id<TGTableSlotData>)data {
	TGCountryPickerRowData *country = (TGCountryPickerRowData *)data;
	self.reservesIndex = country.reservesIndex;
	self.countryTitleLabel.text = country.title;
	self.countryCodeLabel.text = country.code;
	self.accessibilityLabel = country.title;
	self.accessibilityValue = country.code;
	[self setNeedsLayout];
}

- (void)layoutSubviews {
	[super layoutSubviews];
	CGFloat contentWidth = self.contentView.frame.size.width;
	CGFloat cellWidth = self.frame.size.width;
	self.countryTitleLabel.frame = self.reservesIndex ? CGRectMake(9, 12, contentWidth - 54 - 5, 20)
		: CGRectMake(9, 12, contentWidth - 54 - 15, 20);
	self.countryCodeLabel.frame = self.reservesIndex ? CGRectMake(cellWidth - 49 - 32, 12, 50, 20)
		: CGRectMake(cellWidth - 50 - 9, 12, 50, 20);
}

@end
