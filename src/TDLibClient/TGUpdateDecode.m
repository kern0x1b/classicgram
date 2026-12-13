#import "TGUpdateDecode.h"
#import "TDLib.h"
#import "TDObject+Decode.h"
#import "TDRuntime.h"
#import "TGUpdateRoutes.h"

@implementation TGInboxItem {
	NSDictionary *_raw;
	TDUpdate *_typed;
	BOOL _prepared;
}

- (instancetype)initWithRaw:(NSDictionary *)raw typed:(TDUpdate *)typed prepared:(BOOL)prepared {
	self = [super init];
	if (self) {
		_raw = raw;
		_typed = typed;
		_prepared = prepared;
	}
	return self;
}

@end

// Only an update some handler uses is decoded. A response (it has @extra), an unknown kind and an ignored kind
// (the Ignored group in tools/tdlib/route_spec.lua, which no handler reads) are not decoded at all.
TDUpdate *TGUpdateForRouting(NSDictionary *obj, BOOL *isUpdate) {
	*isUpdate = NO;
	NSString *extra = obj[@"@extra"];
	if ([extra isKindOfClass:NSString.class])
		return nil;
	TDUpdateKind kind = TDUpdateKindForTypeName(TDTypeNameOf(obj));
	if (kind == TDUpdateKindUnknown || TGUpdateGroupForKind(kind) == TGUpdateGroupIgnored)
		return nil;
	*isUpdate = YES;
	return [TDUpdate decodeJSON:obj source:TGDecodeSourceUpdate];
}

TGInboxItem *TGPrepareInboxItem(NSDictionary *obj) {
	BOOL isUpdate = NO;
	TDUpdate *typed = TGUpdateForRouting(obj, &isUpdate);
	return [[TGInboxItem alloc] initWithRaw:obj typed:typed prepared:isUpdate];
}
