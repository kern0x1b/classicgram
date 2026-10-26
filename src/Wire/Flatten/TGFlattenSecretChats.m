#import "TGFlattenSecretChats.h"
#import "TGBase64.h"
#import "TGFlattenValues.h"
#import "TDSecretChatState.h"

static NSDictionary *TGFSCDict(id value) {
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

static NSString *TGFSCString(id value) {
	return [value isKindOfClass:NSString.class] ? value : @"";
}

NSString *TGScStateName(NSDictionary *secretChat) {
	NSString *type = TGFSCString(TGFlattenDictOf(TGFSCDict(TGFlattenDictOf(secretChat)[@"state"]))[@"@type"]);
	if (TDSecretChatStateKindForTypeName(type) == TDSecretChatStateKindSecretChatStateReady)
		return @"ready";
	if (TDSecretChatStateKindForTypeName(type) == TDSecretChatStateKindSecretChatStateClosed)
		return @"closed";
	return @"pending";
}

NSData *TGScBase64Decode(NSString *string) {
	return TGBase64Decode(string);
}
