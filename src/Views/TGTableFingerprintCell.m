#import "TGTableFingerprintCell.h"

#import "TGTableFingerprintData.h"

@interface TGTableFingerprintCell ()

@property (nonatomic, strong) UIImageView *gridView;
@property (nonatomic, strong) UILabel *captionLabel;
@property (nonatomic, strong) UILabel *fingerprintLabel;

@end

@implementation TGTableFingerprintCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if (self) {
		self.selectionStyle = UITableViewCellSelectionStyleNone;
		self.backgroundColor = [UIColor clearColor];
		self.contentView.backgroundColor = [UIColor clearColor];

		_gridView = [[UIImageView alloc] init];
		_gridView.layer.borderColor = [UIColor colorWithWhite:0.0f alpha:0.15f].CGColor;
		_gridView.layer.borderWidth = 1.0f;
		[self.contentView addSubview:_gridView];

		_captionLabel = [[UILabel alloc] init];
		_captionLabel.backgroundColor = [UIColor clearColor];
		_captionLabel.numberOfLines = 2;
		_captionLabel.textAlignment = NSTextAlignmentCenter;
		_captionLabel.font = [UIFont systemFontOfSize:13];
		_captionLabel.textColor = [UIColor colorWithWhite:0.0f alpha:0.55f];
		[self.contentView addSubview:_captionLabel];

		_fingerprintLabel = [[UILabel alloc] init];
		_fingerprintLabel.backgroundColor = [UIColor clearColor];
		_fingerprintLabel.numberOfLines = 3;
		_fingerprintLabel.lineBreakMode = NSLineBreakByCharWrapping;
		_fingerprintLabel.textAlignment = NSTextAlignmentCenter;
		_fingerprintLabel.font = [UIFont fontWithName:@"Courier" size:11] ?: [UIFont systemFontOfSize:11];
		_fingerprintLabel.textColor = [UIColor colorWithWhite:0.0f alpha:0.4f];
		[self.contentView addSubview:_fingerprintLabel];
	}
	return self;
}

- (void)layoutSubviews {
	[super layoutSubviews];
	CGFloat width = self.contentView.bounds.size.width;
	self.gridView.frame = CGRectMake((CGFloat)(int)((width - 96) / 2), 14, 96, 96);
	self.captionLabel.frame = CGRectMake(20, 118, width - 40, 30);
	self.fingerprintLabel.frame = CGRectMake(20, 152, width - 40, 46);
}

- (void)configureWithSlotData:(id<TGTableSlotData>)data {
	TGTableFingerprintData *fingerprint = (TGTableFingerprintData *)data;
	self.gridView.image = fingerprint.image;
	self.captionLabel.text = fingerprint.caption;
	self.fingerprintLabel.text = fingerprint.fingerprint;
}

@end
