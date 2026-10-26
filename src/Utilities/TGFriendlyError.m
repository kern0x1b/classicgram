#import "TGFriendlyError.h"

#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGFloodWaitText.h"
#import "TGFloodWaitMessage.h"

BOOL TGErrorMessageIsMachineCode(NSString *message) {
	if (![message isKindOfClass:NSString.class] || !message.length)
		return NO;
	NSCharacterSet *allowed = [NSCharacterSet characterSetWithCharactersInString:
		@"ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_"];
	NSCharacterSet *unexpected = [allowed invertedSet];
	if ([message rangeOfCharacterFromSet:unexpected].location != NSNotFound)
		return NO;
	return [message rangeOfString:@"_"].location != NSNotFound || message.length >= 4;
}

static NSString *TGKnownErrorText(NSString *message) {
	NSString *wait = TGFloodWaitNoticeText(TGFloodWaitSecondsFromMessage(message));
	if (wait.length)
		return wait;
	if ([message hasPrefix:@"FLOOD_WAIT_"] || [message hasPrefix:@"SLOWMODE_WAIT_"])
		return TGStr_Error_TooManyAttempts();
	if ([message isEqualToString:@"USER_PRIVACY_RESTRICTED"])
		return TGStr_Error_PrivacyRestricted();
	if ([message isEqualToString:@"CHAT_ADMIN_REQUIRED"] ||
		[message isEqualToString:@"CHAT_WRITE_FORBIDDEN"] ||
		[message isEqualToString:@"CHAT_SEND_MEDIA_FORBIDDEN"])
		return TGStr_Error_NotAllowedHere();
	if ([message isEqualToString:@"USER_ALREADY_PARTICIPANT"])
		return TGStr_Error_AlreadyAMember();
	if ([message isEqualToString:@"INVITE_HASH_EXPIRED"] ||
		[message isEqualToString:@"INVITE_HASH_INVALID"] ||
		[message isEqualToString:@"INVITE_REQUEST_SENT"])
		return TGStr_Error_InviteLinkNoLongerValid();
	if ([message isEqualToString:@"CHANNELS_TOO_MUCH"])
		return TGStr_Error_TooManyGroupsAndChannels();
	if ([message isEqualToString:@"PEER_ID_INVALID"] ||
		[message isEqualToString:@"USER_NOT_MUTUAL_CONTACT"])
		return TGStr_Error_ChatNoLongerReachable();
	if ([message isEqualToString:@"FILTER_INCLUDE_EMPTY"])
		return TGStr_Error_FolderNeedsAChat();
	if ([message isEqualToString:@"FILTER_TITLE_EMPTY"])
		return TGStr_Error_FolderNeedsAName();
	if ([message isEqualToString:@"FILTERS_TOO_MUCH"])
		return TGStr_Error_TooManyFolders();
	if ([message isEqualToString:@"USERNAME_INVALID"])
		return TGStr_Error_UsernameInvalid();
	if ([message isEqualToString:@"USERNAME_OCCUPIED"] ||
		[message isEqualToString:@"USERNAME_PURCHASE_AVAILABLE"])
		return TGStr_Error_UsernameTaken();
	if ([message isEqualToString:@"USERNAMES_ACTIVE_TOO_MUCH"])
		return TGStr_Username_TooManyActiveLinks();
	if ([message isEqualToString:@"STICKERSET_INVALID"])
		return TGStr_Error_StickerSetGone();
	if ([message isEqualToString:@"MESSAGE_TOO_LONG"])
		return TGStr_Error_MessageTooLong();
	if ([message isEqualToString:@"MEDIA_EMPTY"])
		return TGStr_Error_MediaRejected();
	if ([message isEqualToString:@"Chat not found"] ||
		[message isEqualToString:@"Invalid chat identifier specified"])
		return TGStr_Error_ChatNoLongerReachable();
	if ([message isEqualToString:@"Message not found"] ||
		[message isEqualToString:@"MESSAGE_ID_INVALID"])
		return TGStr_Error_MessageGone();
	if ([message isEqualToString:@"User not found"] ||
		[message isEqualToString:@"USER_ID_INVALID"])
		return TGStr_Error_PersonNotFound();
	if ([message isEqualToString:@"Have no rights to send a message"] ||
		[message isEqualToString:@"Not enough rights"] ||
		[message isEqualToString:@"Have no write access to the chat"])
		return TGStr_Error_NotAllowedHere();
	if ([message isEqualToString:@"Request aborted"] ||
		[message isEqualToString:@"Connection closed"])
		return TGStr_Error_RequestDidNotFinish();
	return nil;
}

NSString *TGFriendlyErrorText(NSString *message, NSString *fallback) {
	NSString *unknownFallback = fallback.length
		? fallback
		: TGStr_Login_UnknownError();
	if (![message isKindOfClass:NSString.class] || !message.length)
		return unknownFallback;
	NSString *known = TGKnownErrorText(message);
	if (known.length)
		return known;
	if (TGErrorMessageIsMachineCode(message))
		return unknownFallback;
	return message;
}
