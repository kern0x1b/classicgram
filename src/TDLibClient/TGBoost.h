#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, TGBoostSourceKind) {
	TGBoostSourcePremium = 0,
	TGBoostSourceGiftCode,
	TGBoostSourceGiveaway,
};

@interface TGBoost : NSObject

@property (nonatomic, copy, readonly) NSString *identifier;
@property (nonatomic, assign, readonly) NSInteger count;
@property (nonatomic, assign, readonly) TGBoostSourceKind source;
@property (nonatomic, assign, readonly) int64_t userId;
@property (nonatomic, copy, readonly) NSString *name;
@property (nonatomic, assign, readonly) BOOL isUnclaimed;

+ (instancetype)boostWithIdentifier:(NSString *)identifier
							  count:(NSInteger)count
							 source:(TGBoostSourceKind)source
							 userId:(int64_t)userId
							   name:(NSString *)name
						isUnclaimed:(BOOL)isUnclaimed;

@end

NS_ASSUME_NONNULL_END
