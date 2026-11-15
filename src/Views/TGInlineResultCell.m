#import "TGInlineResultCell.h"
#import "TGTheme.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGInlineResultItem.h"

static NSString *TGInlineResultKindLabel(TDInlineQueryResultKind kind) {
	switch (kind) {
		case TDInlineQueryResultKindInlineQueryResultPhoto:
			return TGStr_Message_Photo();
		case TDInlineQueryResultKindInlineQueryResultVideo:
			return TGStr_Message_Video();
		case TDInlineQueryResultKindInlineQueryResultAnimation:
			return TGStr_Message_Animation();
		case TDInlineQueryResultKindInlineQueryResultSticker:
			return TGStr_Message_Sticker();
		case TDInlineQueryResultKindInlineQueryResultDocument:
			return TGStr_Message_File();
		case TDInlineQueryResultKindInlineQueryResultAudio:
			return TGStr_Attachment_Audio();
		case TDInlineQueryResultKindInlineQueryResultVoiceNote:
			return TGStr_Message_Audio();
		case TDInlineQueryResultKindInlineQueryResultLocation:
			return TGStr_Message_Location();
		case TDInlineQueryResultKindInlineQueryResultVenue:
			return TGStr_Story_Areas_Venue();
		case TDInlineQueryResultKindInlineQueryResultContact:
			return TGStr_Message_Contact();
		case TDInlineQueryResultKindInlineQueryResultGame:
			return TGStr_Message_Game();
		case TDInlineQueryResultKindInlineQueryResultArticle:
			return TGStr_Attachment_Article();
		case TDInlineQueryResultKindUnknown:
			return nil;
	}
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

- (void)configureWithItem:(TGInlineResultItem *)item {
	self.textLabel.text = item.title.length ? item.title : TGInlineResultKindLabel(item.kind);
	self.textLabel.font = [UIFont boldSystemFontOfSize:15];
	self.textLabel.textColor = [[TGTheme shared] primaryTextColour];
	self.detailTextLabel.text = item.detail;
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
