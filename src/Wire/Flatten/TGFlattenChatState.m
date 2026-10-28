#import "TGFlattenChatState.h"
#import "TGFlattenValues.h"

NSString *TGScopeForChatFlags(BOOL isChannel, BOOL isGroup) {
	if (isChannel)
		return @"channels";
	if (isGroup)
		return @"groups";
	return @"private";
}

BOOL TGEffectiveChatMuted(BOOL useDefaultMuteFor, long long chatMuteFor, long long scopeDefaultMuteFor) {
	if (useDefaultMuteFor)
		return scopeDefaultMuteFor > 0;
	return chatMuteFor > 0;
}

NSDictionary *TGFlattenFileObjectState(NSDictionary *file) {
	if (![file isKindOfClass:NSDictionary.class])
		return nil;
	NSDictionary *local = [TGFlattenDictOf(file)[@"local"] isKindOfClass:NSDictionary.class]
		? TGFlattenDictOf(file)[@"local"]
		: @{};
	long long size = TGFlattenLongLong(TGFlattenDictOf(file)[@"size"]);
	if (size <= 0)
		size = TGFlattenLongLong(TGFlattenDictOf(file)[@"expected_size"]);
	NSString *path = [TGFlattenDictOf(local)[@"path"] isKindOfClass:NSString.class] ? TGFlattenDictOf(local)[@"path"] : @"";
	return @{
		@"fileId" : TGFlattenDictOf(file)[@"id"] ?: @0,
		@"size" : @(size),
		@"downloaded" : TGFlattenDictOf(local)[@"downloaded_size"] ?: @0,
		@"complete" : @(TGFlattenBool(TGFlattenDictOf(local)[@"is_downloading_completed"])),
		@"active" : @(TGFlattenBool(TGFlattenDictOf(local)[@"is_downloading_active"])),
		@"path" : path,
	};
}
