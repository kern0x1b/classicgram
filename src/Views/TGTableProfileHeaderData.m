#import "TGTableProfileHeaderData.h"

@implementation TGTableProfileHeaderData

+ (instancetype)dataWithName:(NSString *)name status:(NSString *)status avatar:(UIImage *)avatar {
	TGTableProfileHeaderData *data = [[self alloc] init];
	data->_name = [name copy];
	data->_status = [status copy];
	data->_avatar = avatar;
	return data;
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGTableProfileHeaderData class]])
		return NO;
	TGTableProfileHeaderData *other = (TGTableProfileHeaderData *)data;
	return [self.name isEqualToString:other.name] && [self.status isEqualToString:other.status] && self.avatar == other.avatar;
}

@end
