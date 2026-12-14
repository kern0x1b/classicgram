#import "TGUpdateDecode.h"
#import "TDLib.h"
#import "TDObject+Decode.h"

@interface TGInboxItem ()
- (instancetype)initWithRaw:(NSDictionary *)raw typed:(nullable TDUpdate *)typed prepared:(BOOL)prepared;
@end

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

TDUpdate *TGUpdateForRouting(NSDictionary *obj, BOOL *isUpdate) {
	NSString *extra = obj[@"@extra"];
	if ([extra isKindOfClass:NSString.class]) {
		*isUpdate = NO;
		return nil;
	}
	NSString *type = obj[@"@type"];
	if (TDUpdateKindForTypeName(type) == TDUpdateKindUnknown) {
		*isUpdate = NO;
		return nil;
	}
	*isUpdate = YES;
	return [TDUpdate decodeJSON:obj source:TGDecodeSourceUpdate];
}

TGInboxItem *TGPrepareInboxItem(NSDictionary *obj) {
	BOOL isUpdate = NO;
	TDUpdate *typed = TGUpdateForRouting(obj, &isUpdate);
	return [[TGInboxItem alloc] initWithRaw:obj typed:typed prepared:isUpdate];
}
