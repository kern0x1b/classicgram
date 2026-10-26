#import "TGInlineResultCell.h"
#import "TGTheme.h"
#import "TGLocalization.h"
#import "TGStrings.h"

static NSString *TGInlineResultKindLabel(NSString *kind) {
	if ([kind isEqualToString:@"photo"])
		return TGStr_Message_Photo();
	if ([kind isEqualToString:@"video"])
		return TGStr_Message_Video();
	if ([kind isEqualToString:@"animation"])
		return TGStr_Message_Animation();
	if ([kind isEqualToString:@"sticker"])
		return TGStr_Message_Sticker();
	if ([kind isEqualToString:@"document"])
		return TGStr_Message_File();
	if ([kind isEqualToString:@"audio"])
		return TGStr_Attachment_Audio();
	if ([kind isEqualToString:@"voiceNote"])
		return TGStr_Message_Audio();
	if ([kind isEqualToString:@"location"])
		return TGStr_Message_Location();
	if ([kind isEqualToString:@"venue"])
		return TGStr_Story_Areas_Venue();
	if ([kind isEqualToString:@"contact"])
		return TGStr_Message_Contact();
	if ([kind isEqualToString:@"game"])
		return TGStr_Message_Game();
	if ([kind isEqualToString:@"article"])
		return TGStr_Attachment_Article();
	return @"";
}

@implementation TGInlineResultCell

+ (NSString *)reuseIdentifier {
	return @"TGInlineResultCell";
}

- (id)initWithReuseIdentifier:(NSString *)reuseIdentifier {
	self = [super initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:reuseIdentifier];
	if (self != nil)
		[[TGTheme shared] styleCell:self];
	return self;
}

- (void)configureWithResult:(NSDictionary *)result {
	NSString *title = result[@"title"];
	self.textLabel.text = title.length ? title : TGInlineResultKindLabel(result[@"kind"]);
	self.textLabel.font = [UIFont boldSystemFontOfSize:15];
	self.textLabel.textColor = [[TGTheme shared] primaryTextColour];
	self.detailTextLabel.text = result[@"description"];
	self.detailTextLabel.font = [UIFont systemFontOfSize:13];
	self.detailTextLabel.textColor = [[TGTheme shared] secondaryTextColour];
	self.imageView.image = nil;
	self.textLabel.textAlignment = NSTextAlignmentLeft;
	self.accessoryType = UITableViewCellAccessoryNone;
}

- (void)configureAsButtonWithText:(NSString *)text {
	self.textLabel.text = text.length ? text : TGStr_Chat_StartBot();
	self.textLabel.font = [UIFont boldSystemFontOfSize:15];
	self.textLabel.textColor = [[TGTheme shared] accentColour];
	self.textLabel.textAlignment = NSTextAlignmentCenter;
	self.detailTextLabel.text = nil;
	self.imageView.image = nil;
	self.accessoryType = UITableViewCellAccessoryNone;
}

@end
