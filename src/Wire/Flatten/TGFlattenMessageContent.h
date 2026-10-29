#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

extern const NSInteger kSelfDestructViewOnce;

@class TDMessageSelfDestructType;

BOOL TGMCHasMediaInfo(NSDictionary * _Nullable message);
TDMessageSelfDestructType *_Nullable TGMCSelfDestruct(NSInteger seconds);

NS_ASSUME_NONNULL_END
