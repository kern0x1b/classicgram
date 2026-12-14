#import "TGTableLocationMapData.h"

@implementation TGTableLocationMapData

+ (instancetype)dataWithLatitude:(double)latitude longitude:(double)longitude {
	TGTableLocationMapData *data = [[self alloc] init];
	data->_latitude = latitude;
	data->_longitude = longitude;
	return data;
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGTableLocationMapData class]])
		return NO;
	TGTableLocationMapData *other = (TGTableLocationMapData *)data;
	return self.latitude == other.latitude && self.longitude == other.longitude;
}

@end
