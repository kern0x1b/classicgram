#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface TDObject : NSObject

@property (nonatomic, readonly, copy, nullable) NSString *typeName;
@property (nonatomic, readonly, copy, nullable) NSDictionary *rawJSON;
@property (nonatomic, readonly) BOOL isUnknown;

+ (nullable instancetype)objectWithJSON:(nullable id)json;
+ (BOOL)isAbstract;
/// The TDLib @type of a concrete class; generated classes override it. Abstract classes return nil.
+ (nullable NSString *)tdTypeName;

- (instancetype)initWithJSON:(NSDictionary *)json;
- (instancetype)initWithUnknownJSON:(NSDictionary *)json;
- (NSDictionary *)jsonRepresentation;

@end

@interface TDFunction : TDObject

+ (Class)resultClass;

@end

NS_ASSUME_NONNULL_END
