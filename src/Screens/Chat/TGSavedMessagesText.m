#import "TGSavedMessagesText.h"
#import "TDLib.h"
#import "TGMessagePreview.h"
#import "TGMessagePresentation.h"
#import "TGClient+Private.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGStringTruncation.h"

TDSearchMessagesFilter *TGSavedFilterForScope(NSInteger scope) {
	switch (scope) {
		case 0:
			return nil;
		case 1:
			return [[TDSearchMessagesFilterPhotoAndVideo alloc] init];
		case 2:
			return [[TDSearchMessagesFilterDocument alloc] init];
		case 3:
			return [[TDSearchMessagesFilterAudio alloc] init];
		case 4:
			return [[TDSearchMessagesFilterUrl alloc] init];
		default:
			return nil;
	}
	return nil;
}

NSString *TGSavedEmptyTitleForScope(NSInteger scope) {
	switch (scope) {
		case 0:
			return TGStr_Chat_SavedMessages_NoSavedMessages();
		case 1:
			return TGStr_Chat_SavedMessages_NoMedia();
		case 2:
			return TGStr_Chat_SavedMessages_NoFiles();
		case 3:
			return TGStr_Chat_SavedMessages_NoMusic();
		case 4:
			return TGStr_Chat_SavedMessages_NoLinks();
	}
	return TGStr_Chat_SavedMessages_NoSavedMessages();
}

NSString *TGSavedEmptyTextForScope(NSInteger scope) {
	switch (scope) {
		case 0:
			return TGStr_Chat_SavedMessages_NoSavedMessagesText();
		case 1:
			return TGStr_Chat_SavedMessages_NoMediaText();
		case 2:
			return TGStr_Chat_SavedMessages_NoFilesText();
		case 3:
			return TGStr_Chat_SavedMessages_NoMusicText();
		case 4:
			return TGStr_Chat_SavedMessages_NoLinksText();
	}
	return TGStr_Chat_SavedMessages_NoSavedMessagesText();
}

NSString *TGSavedKindLabel(NSString *kind) {
	if (![kind isKindOfClass:NSString.class])
		return nil;
	if ([kind isEqualToString:@"messagePhoto"])
		return TGStr_Message_Photo();
	if ([kind isEqualToString:@"messageVideo"])
		return TGStr_Message_Video();
	if ([kind isEqualToString:@"messageVideoNote"])
		return TGStr_Message_VideoMessage();
	if ([kind isEqualToString:@"messageVoiceNote"])
		return TGStr_Message_Audio();
	if ([kind isEqualToString:@"messageAudio"])
		return TGStr_SharedMedia_CategoryOther();
	if ([kind isEqualToString:@"messageDocument"])
		return TGStr_Message_File();
	if ([kind isEqualToString:@"messageAnimation"])
		return TGStr_Message_Animation();
	if ([kind isEqualToString:@"messageSticker"])
		return TGStr_Message_Sticker();
	return TGMessageKindLabel(kind);
}

NSString *TGSavedShortText(NSDictionary *message, NSUInteger limit) {
	NSString *text = [TGMessagePresentation presentationOfFlat:message context:TGCurrentFlattenContext()].text;
	if (![text isKindOfClass:NSString.class] || !text.length)
		text = TGStr_SharedMedia_CategoryMedia();
	if (text.length > limit)
		text = [TGSafeSubstringToIndex(text, limit) stringByAppendingString:@"…"];
	return text;
}

NSString *TGSavedTagEmoji(TDSavedMessagesTag *tag) {
	TDReactionType *type = tag.tag;
	return [type isKindOfClass:TDReactionTypeEmoji.class] ? ((TDReactionTypeEmoji *)type).emoji : nil;
}

int64_t TGSavedTagCustomEmojiId(TDSavedMessagesTag *tag) {
	TDReactionType *type = tag.tag;
	return [type isKindOfClass:TDReactionTypeCustomEmoji.class] ? ((TDReactionTypeCustomEmoji *)type).customEmojiId : 0;
}

NSString *TGSavedTopicKind(TDSavedMessagesTopic *topic) {
	switch (topic.type.kind) {
		case TDSavedMessagesTopicTypeKindSavedMessagesTopicTypeMyNotes:
			return @"myNotes";
		case TDSavedMessagesTopicTypeKindSavedMessagesTopicTypeAuthorHidden:
			return @"authorHidden";
		case TDSavedMessagesTopicTypeKindUnknown:
		case TDSavedMessagesTopicTypeKindSavedMessagesTopicTypeSavedFromChat:
			return @"";
	}
}
