#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, TGDecodeSource) {
	TGDecodeSourceUpdate = 0,
	TGDecodeSourceAnswer,
	TGDecodeSourcePersisted,
	TGDecodeSourceLocal
};

@interface TGDecodeFaultRecord : NSObject

@property (nonatomic, readonly, copy) NSString *typeName;
@property (nonatomic, readonly) TGDecodeSource source;
@property (nonatomic, readonly, copy) NSString *reason;
@property (nonatomic, readonly, copy) NSDate *date;
@property (nonatomic, readonly) NSUInteger count;

- (instancetype)initWithTypeName:(NSString *)typeName source:(TGDecodeSource)source reason:(NSString *)reason date:(NSDate *)date;

@end

@interface TGDecodeFault : NSObject

+ (void)reportTypeName:(NSString *)typeName source:(TGDecodeSource)source reason:(NSString *)reason;
+ (NSArray<TGDecodeFaultRecord *> *)recentFaults;
+ (void)setHandler:(void (^_Nullable)(TGDecodeFaultRecord *record))handler;
+ (void)clear;
+ (NSString *)textDump;
+ (void)persistToPath:(nullable NSString *)path;
+ (void)persistInCachesDirectory;
+ (NSString *)persistedText;

@end

NS_ASSUME_NONNULL_END
