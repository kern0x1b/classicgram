#import "TGSecretChatDerivation.h"
#import "TDChatType.h"
#import "TDChatTypeSecret.h"
#import "TDSecretChat.h"

NSString *_Nullable TGSecretChatStateName(TDSecretChatStateKind kind) {
	switch (kind) {
		case TDSecretChatStateKindSecretChatStateReady:
			return @"ready";
		case TDSecretChatStateKindSecretChatStateClosed:
			return @"closed";
		case TDSecretChatStateKindSecretChatStatePending:
			return @"pending";
		case TDSecretChatStateKindUnknown:
			return nil;
	}
	return nil;
}

int32_t TGSecretChatSecretIdForType(TDChatType *_Nullable type) {
	if (type.kind != TDChatTypeKindChatTypeSecret)
		return 0;
	return ((TDChatTypeSecret *)type).secretChatId;
}

int64_t TGSecretChatPeerUserIdForType(TDChatType *_Nullable type) {
	if (type.kind != TDChatTypeKindChatTypeSecret)
		return 0;
	return ((TDChatTypeSecret *)type).userId;
}

TGSecretChatStatus TGSecretChatStatusForStateName(NSString *_Nullable state, BOOL isOutbound) {
	if ([state isEqualToString:@"ready"])
		return TGSecretChatStatusNone;
	if ([state isEqualToString:@"closed"])
		return TGSecretChatStatusRejected;
	if ([state isEqualToString:@"pending"])
		return isOutbound ? TGSecretChatStatusAwaitingEncryption : TGSecretChatStatusProcessing;
	return TGSecretChatStatusUnknown;
}

NSDictionary *_Nullable TGSecretChatInfoFrom(TDSecretChat *secret, int64_t chatId, NSString *_Nullable name) {
	NSString *state = TGSecretChatStateName(secret.state.kind);
	if (!state)
		return nil;
	NSMutableDictionary *info = [@{
		@"secretChatId" : @(secret.identifier),
		@"chatId" : @(chatId),
		@"state" : state,
		@"isOutbound" : @(secret.isOutbound),
	} mutableCopy];
	if (name)
		info[@"name"] = name;
	return info;
}

NSArray *_Nullable TGSecretKeyGridCells(NSData *_Nullable hash) {
	if (hash.length < 36)
		return nil;
	const unsigned char *bytes = hash.bytes;
	NSMutableArray *cells = [NSMutableArray arrayWithCapacity:144];
	for (NSInteger i = 0; i < 36; i++) {
		unsigned char byte = bytes[i];
		[cells addObject:@((byte >> 6) & 0x03)];
		[cells addObject:@((byte >> 4) & 0x03)];
		[cells addObject:@((byte >> 2) & 0x03)];
		[cells addObject:@(byte & 0x03)];
	}
	return cells;
}
