#import "TGAccountRowCell.h"
#import "TGAccountsItem.h"
#import "TGTheme.h"
#import "TGTableUnreadBadge.h"
#import "TGIcons.h"
#import "TGLocalization.h"

static const CGFloat kAccountRowCellAvatarSide = 38.0f;

static UIColor *TGAccountRowCellSubtitleColour(void) {
	return [[TGTheme shared] secondaryTextColour];
}

@implementation TGAccountRowCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:reuseIdentifier];
	if (!self)
		return nil;

	return self;
}

- (void)applyItem:(TGAccountsItem *)item {
	[[TGTheme shared] styleCell:self];

	self.textLabel.text = item.titleText;
	self.textLabel.font = [UIFont boldSystemFontOfSize:17];
	self.textLabel.textColor = [[TGTheme shared] groupedTitleColour];
	self.textLabel.highlightedTextColor = [UIColor whiteColor];

	self.detailTextLabel.text = item.subtitleText;
	self.detailTextLabel.font = [UIFont systemFontOfSize:13];
	self.detailTextLabel.textColor = TGAccountRowCellSubtitleColour();
	self.detailTextLabel.highlightedTextColor = [UIColor whiteColor];

	UIImage *avatar = [TGIcons avatarWithInitials:item.initials
											 size:kAccountRowCellAvatarSide
										 colourId:item.userId];
	self.imageView.image = avatar;
	self.imageView.layer.cornerRadius = 6.0f;
	self.imageView.clipsToBounds = YES;

	if (item.current) {
		self.accessoryType = UITableViewCellAccessoryCheckmark;
		self.accessoryView = nil;
	} else {
		UIView *badge = TGTableUnreadBadge(item.unreadCount);
		self.accessoryType = UITableViewCellAccessoryNone;
		self.accessoryView = badge;
	}
}

@end
