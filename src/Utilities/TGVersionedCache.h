#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

NSDictionary *TGVersionedEnvelopeForPayload(id payload, NSInteger format);
id _Nullable TGVersionedPayloadAtPath(NSString *path, NSInteger format, NSString *label);

NS_ASSUME_NONNULL_END
