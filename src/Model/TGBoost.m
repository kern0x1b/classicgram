#import "TGBoost.h"
#import "TDLib.h"

@implementation TGBoost

- (instancetype)initWithIdentifier:(NSString *)identifier
							 count:(NSInteger)count
							source:(TDChatBoostSource *)source
							  name:(NSString *)name {
	self = [super init];
	if (self) {
		_identifier = [identifier copy];
		_count = count;
		_source = source;
		_name = [name copy];
	}
	return self;
}

+ (int64_t)userIdOfSource:(TDChatBoostSource *)source {
	if ([source isKindOfClass:TDChatBoostSourceGiftCode.class])
		return ((TDChatBoostSourceGiftCode *)source).userId;
	if ([source isKindOfClass:TDChatBoostSourceGiveaway.class])
		return ((TDChatBoostSourceGiveaway *)source).userId;
	if ([source isKindOfClass:TDChatBoostSourcePremium.class])
		return ((TDChatBoostSourcePremium *)source).userId;
	return 0;
}

- (int64_t)userId {
	return [TGBoost userIdOfSource:self.source];
}

- (BOOL)isUnclaimed {
	return [self.source isKindOfClass:TDChatBoostSourceGiveaway.class] && ((TDChatBoostSourceGiveaway *)self.source).isUnclaimed;
}

@end
