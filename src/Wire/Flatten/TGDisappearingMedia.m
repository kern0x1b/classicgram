#import "TGDisappearingMedia.h"

#import "TDMessageContent.h"
#import "TGLocalization.h"
#import "TGFlattenValues.h"

BOOL TGMediaContentDisappears(NSDictionary *content) {
	if (![content isKindOfClass:NSDictionary.class])
		return NO;
	if (TGFlattenBool(TGFlattenDictOf(content)[@"is_secret"]))
		return YES;
	return [TGFlattenDictOf(content)[@"self_destruct_type"] isKindOfClass:NSDictionary.class];
}

BOOL TGMessageDisappears(NSDictionary *message) {
	if (![message isKindOfClass:NSDictionary.class])
		return NO;
	if ([TGFlattenDictOf(message)[@"self_destruct_type"] isKindOfClass:NSDictionary.class])
		return YES;
	return TGMediaContentDisappears(TGFlattenDictOf(message)[@"content"]);
}

NSString *TGDisappearingMediaLabel(NSString *contentType) {
	if (![contentType isKindOfClass:NSString.class])
		return nil;
	TDMessageContentKind contentKind = TDMessageContentKindForTypeName(contentType);
	switch (contentKind) {
		case TDMessageContentKindMessagePhoto:
			return TGL(@"SecretImage.Title", @"Disappearing Photo");
		case TDMessageContentKindMessageVideo:
			return TGL(@"SecretVideo.Title", @"Disappearing Video");
		case TDMessageContentKindMessageVoiceNote:
			return TGL(@"SecretVoice.Title", @"Disappearing Voice Message");
		case TDMessageContentKindMessageVideoNote:
			return TGL(@"SecretVideoMessage.Title", @"Disappearing Video Message");
		default:
			break;
	}
	return nil;
}
