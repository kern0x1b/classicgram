#import "TDObject.h"
#import "TGDecodeFault.h"

NS_ASSUME_NONNULL_BEGIN

@interface TDObject (Decode)

+ (nullable instancetype)decodeJSON:(nullable id)json source:(TGDecodeSource)source;

@end

NS_ASSUME_NONNULL_END
