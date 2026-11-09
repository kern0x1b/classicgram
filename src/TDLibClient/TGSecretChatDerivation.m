#import "TGSecretChatDerivation.h"
#import "TGStrings.h"
#import "TDLib.h"

TDError *TGSecretChatFailure(void) {
	return [[TDError alloc] initWithCode:500 message:TGStr_Login_UnknownError()];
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

TGSecretChatStatus TGSecretChatStatusForState(TDSecretChatStateKind kind, BOOL isOutbound) {
	switch (kind) {
		case TDSecretChatStateKindSecretChatStateReady:
			return TGSecretChatStatusNone;
		case TDSecretChatStateKindSecretChatStateClosed:
			return TGSecretChatStatusRejected;
		case TDSecretChatStateKindSecretChatStatePending:
			return isOutbound ? TGSecretChatStatusAwaitingEncryption : TGSecretChatStatusProcessing;
		case TDSecretChatStateKindUnknown:
			return TGSecretChatStatusUnknown;
	}
	return TGSecretChatStatusUnknown;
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
