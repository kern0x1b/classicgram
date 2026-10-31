#import "TDObject+Decode.h"
#import "TDStrictDecode.h"
#import "TDError.h"

@implementation TDObject (Decode)

+ (instancetype)decodeJSON:(id)json source:(TGDecodeSource)source {
	if (!json || json == NSNull.null)
		return nil;
	TDError *error = nil;
	id object = [self objectWithJSON:json error:&error];
	if (!object)
		[TGDecodeFault reportTypeName:NSStringFromClass(self) source:source reason:error.message ?: @"no reason"];
	return object;
}

@end
