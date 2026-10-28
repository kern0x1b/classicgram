#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

extern const NSInteger kSelfDestructViewOnce;

@class TDMessageSelfDestructType;

NSDictionary * _Nullable TGMCMediaInfo(NSDictionary * _Nullable message);
NSArray *TGMCFlattenEntities(id _Nullable rawEntities);
NSString *TGMCEntityKind(NSString * _Nullable typeName);
TDMessageSelfDestructType *_Nullable TGMCSelfDestruct(NSInteger seconds);
NSData *TGMCBase64(id _Nullable value);

NS_ASSUME_NONNULL_END
