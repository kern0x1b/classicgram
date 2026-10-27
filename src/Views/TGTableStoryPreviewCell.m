#import "TGTableStoryPreviewCell.h"

#import "TGTableStoryPreviewData.h"

static const CGFloat kTGTableStoryPreviewPlateHeight = 124;
static const CGFloat kTGTableStoryPreviewPlateTop = 12;

@interface TGTableStoryPreviewCell ()

@property (nonatomic, strong) UIImageView *thumb;

@end

@implementation TGTableStoryPreviewCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
	if (self) {
		self.selectionStyle = UITableViewCellSelectionStyleNone;
		self.backgroundColor = [UIColor clearColor];
		self.contentView.backgroundColor = [UIColor clearColor];

		_thumb = [[UIImageView alloc] init];
		_thumb.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
		_thumb.backgroundColor = [UIColor blackColor];
		_thumb.contentMode = UIViewContentModeScaleAspectFill;
		_thumb.clipsToBounds = YES;
		_thumb.layer.cornerRadius = 6.0f;
		[self.contentView addSubview:_thumb];
	}
	return self;
}

- (void)configureWithSlotData:(id<TGTableSlotData>)data {
	self.thumb.image = ((TGTableStoryPreviewData *)data).preview;
	[self setNeedsLayout];
}

- (void)layoutSubviews {
	[super layoutSubviews];
	CGFloat plateWidth = floor(kTGTableStoryPreviewPlateHeight * 9.0f / 16.0f);
	CGFloat width = self.contentView.bounds.size.width;
	self.thumb.frame = CGRectMake(floor((width - plateWidth) / 2.0f), kTGTableStoryPreviewPlateTop,
		plateWidth, kTGTableStoryPreviewPlateHeight);
}

@end
