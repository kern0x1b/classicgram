#import "TGBoost.h"

@implementation TGBoost

+ (instancetype)boostWithIdentifier:(NSString *)identifier
							  count:(NSInteger)count
							 source:(TGBoostSourceKind)source
							 userId:(int64_t)userId
							   name:(NSString *)name
						isUnclaimed:(BOOL)isUnclaimed {
	TGBoost *boost = [[TGBoost alloc] init];
	boost->_identifier = identifier ?: @"";
	boost->_count = count;
	boost->_source = source;
	boost->_userId = userId;
	boost->_name = name ?: @"";
	boost->_isUnclaimed = isUnclaimed;
	return boost;
}

@end
