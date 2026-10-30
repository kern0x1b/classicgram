#import "TGDisappearingMedia.h"

#import "TDLib.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGFlattenValues.h"

BOOL TGMediaContentDisappears(TDMessageContent *content) {
	switch (content.kind) {
		case TDMessageContentKindMessagePhoto:
			return ((TDMessagePhoto *)content).isSecret;
		case TDMessageContentKindMessageVideo:
			return ((TDMessageVideo *)content).isSecret;
		case TDMessageContentKindMessageVideoNote:
			return ((TDMessageVideoNote *)content).isSecret;
		case TDMessageContentKindMessageAnimation:
			return ((TDMessageAnimation *)content).isSecret;
		default:
			return NO;
	}
}

BOOL TGMessageDisappearsTyped(TDMessage *message) {
	return message.selfDestructType != nil || TGMediaContentDisappears(message.content);
}

BOOL TGMessageDisappears(NSDictionary *message) {
	if (![message isKindOfClass:NSDictionary.class])
		return NO;
	if ([TGFlattenDictOf(message)[@"self_destruct_type"] isKindOfClass:NSDictionary.class])
		return YES;
	return TGMediaContentDisappears([TDMessageContent objectWithJSON:TGFlattenDictOf(message)[@"content"]]);
}

NSString *TGDisappearingMediaLabel(TDMessageContent *content) {
	switch (content.kind) {
		case TDMessageContentKindMessagePhoto:
			return TGStr_SecretImage_Title();
		case TDMessageContentKindMessageVideo:
			return TGStr_SecretVideo_Title();
		case TDMessageContentKindMessageVoiceNote:
			return TGStr_SecretVoice_Title();
		case TDMessageContentKindMessageVideoNote:
			return TGStr_SecretVideoMessage_Title();
		default:
			break;
	}
	return nil;
}
