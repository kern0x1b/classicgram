#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

extern const NSInteger kSelfDestructViewOnce;

@class TDMessageSelfDestructType;

BOOL TGMCHasMediaInfo(NSDictionary * _Nullable message);
NSArray *TGMCFlattenEntities(id _Nullable rawEntities);
NSString *TGMCEntityKind(NSString * _Nullable typeName);
TDMessageSelfDestructType *_Nullable TGMCSelfDestruct(NSInteger seconds);

NS_ASSUME_NONNULL_END
