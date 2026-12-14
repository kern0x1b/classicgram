#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

extern const NSInteger kSelfDestructViewOnce;

@class TDMessage;
@class TDMessageSelfDestructType;

BOOL TGMCHasMediaInfo(TDMessage * _Nullable message);
TDMessageSelfDestructType *_Nullable TGMCSelfDestruct(NSInteger seconds);

NS_ASSUME_NONNULL_END
