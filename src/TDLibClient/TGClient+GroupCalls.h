#import "TGClient.h"

NS_ASSUME_NONNULL_BEGIN

@class TDError;
@class TGGroupCallInfo;

@interface TGClient (GroupCalls)

- (void)groupCallInfo:(int32_t)groupCallId
		   completion:(void (^ _Nullable)(TGGroupCallInfo * _Nullable info, TDError * _Nullable error))completion;

@end

NS_ASSUME_NONNULL_END
