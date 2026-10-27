#import "TGStarsRowCell.h"
#import "TGStarsRowData.h"
#import "TGTheme.h"

@interface TGStarsRowCell ()

- (UILabel *)labelWithText:(NSString *)text colour:(UIColor *)colour font:(UIFont *)font;

@end

@implementation TGStarsRowCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	return [super initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:reuseIdentifier];
}

- (void)configureWithSlotData:(id<TGTableSlotData>)slotData {
	TGStarsRowData *data = (TGStarsRowData *)slotData;
	TGTheme *theme = [TGTheme shared];
	[theme styleCell:self];
	self.accessoryType = UITableViewCellAccessoryNone;
	self.accessoryView = nil;
	self.selectionStyle = data.selectable ? UITableViewCellSelectionStyleBlue : UITableViewCellSelectionStyleNone;
	self.imageView.image = data.avatar;

	self.textLabel.text = data.title ?: @"";
	self.textLabel.font = [UIFont systemFontOfSize:16];
	self.textLabel.textColor = data.titleColour ?: [theme groupedTitleColour];
	self.textLabel.shadowColor = nil;
	self.textLabel.shadowOffset = CGSizeZero;
	self.textLabel.textAlignment = NSTextAlignmentLeft;
	self.detailTextLabel.text = data.detail ?: @"";
	self.detailTextLabel.font = [UIFont systemFontOfSize:13];
	self.detailTextLabel.textColor = data.detailColour ?: [theme secondaryTextColour];

	if (data.style == TGStarsRowStyleBalance) {
		self.textLabel.font = [UIFont boldSystemFontOfSize:17];
		self.detailTextLabel.text = @"";
		self.accessoryView = [self labelWithText:data.detail ?: @""
										  colour:data.detailColour ?: [theme secondaryTextColour]
											font:[UIFont systemFontOfSize:16]];
	} else if (data.style == TGStarsRowStyleStatus) {
		self.textLabel.font = [UIFont boldSystemFontOfSize:14];
		self.textLabel.shadowColor = [UIColor colorWithWhite:1.0f alpha:0.5f];
		self.textLabel.shadowOffset = CGSizeMake(0, 1);
		self.textLabel.textAlignment = NSTextAlignmentCenter;
		self.detailTextLabel.text = @"";
		self.imageView.image = nil;
	} else if (data.style == TGStarsRowStyleAction) {
		self.textLabel.font = [UIFont boldSystemFontOfSize:17];
		self.detailTextLabel.text = @"";
		self.imageView.image = nil;
	} else if (data.accessoryText.length) {
		self.accessoryView = [self labelWithText:data.accessoryText
										  colour:data.accessoryColour ?: [theme secondaryTextColour]
											font:[UIFont boldSystemFontOfSize:16]];
	}
}

- (UILabel *)labelWithText:(NSString *)text colour:(UIColor *)colour font:(UIFont *)font {
	UILabel *label = [[UILabel alloc] init];
	label.text = text;
	label.font = font;
	label.backgroundColor = [UIColor clearColor];
	label.textAlignment = NSTextAlignmentRight;
	label.textColor = colour;
	CGSize size = [text sizeWithFont:font];
	label.frame = CGRectMake(0, 0, ceil(size.width) + 2, 20);
	return label;
}

@end
