#import "TGTableQRCodeCell.h"

#import "TGTableQRCodeData.h"
#import "TGQRImage.h"

static const CGFloat kQRCodeCellInset = 20.0f;

@interface TGTableQRCodeCell ()

@property (nonatomic, strong) TGQRCodeView *codeView;

@end

@implementation TGTableQRCodeCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if (self) {
		self.selectionStyle = UITableViewCellSelectionStyleNone;
		_codeView = [[TGQRCodeView alloc] initWithFrame:CGRectZero];
		[self.contentView addSubview:_codeView];
	}
	return self;
}

- (void)layoutSubviews {
	[super layoutSubviews];
	CGSize size = self.contentView.bounds.size;
	CGFloat side = MIN(size.width, size.height) - kQRCodeCellInset * 2;
	if (side < 0)
		side = 0;
	self.codeView.frame = CGRectMake((CGFloat)(int)((size.width - side) / 2),
		(CGFloat)(int)((size.height - side) / 2), (CGFloat)(int)side, (CGFloat)(int)side);
}

- (void)configureWithSlotData:(id<TGTableSlotData>)data {
	self.codeView.text = ((TGTableQRCodeData *)data).text;
	[self setNeedsLayout];
}

@end
