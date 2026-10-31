#import "TGBusinessLocationScreenBridge.h"
#import "TGBusinessLocationContent.h"
#import "TGBusinessService.h"
#import "TDLib.h"

@implementation TGBusinessLocationScreenBridge {
	NSString *_addressText;
	BOOL _hasPoint;
	double _latitude;
	double _longitude;
}

- (instancetype)init {
	self = [super init];
	if (self) {
		_addressText = @"";
	}
	return self;
}

- (TGBusinessLocationContent *)content {
	TGBusinessLocationContent *content = [[TGBusinessLocationContent alloc] init];
	content.addressText = _addressText;
	content.hasPoint = _hasPoint;
	content.latitude = _latitude;
	content.longitude = _longitude;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[TGBusinessService businessSettingsWithCompletion:^(TDBusinessInfo *info, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			completion([NSError errorWithDomain:@"TGBusinessLocationScreenBridge" code:0 userInfo:nil]);
			return;
		}
		TDBusinessLocation *location = info.location;
		strongSelf->_addressText = location.address ?: @"";
		strongSelf->_hasPoint = location.location != nil;
		strongSelf->_latitude = location.location.latitude;
		strongSelf->_longitude = location.location.longitude;
		completion(nil);
	}];
}

- (void)saveAddress:(NSString *)addressText latitude:(double)latitude longitude:(double)longitude hasPoint:(BOOL)hasPoint completion:(void (^)(NSError *error))completion {
	[TGBusinessService setBusinessAddress:addressText latitude:latitude longitude:longitude hasPoint:hasPoint completion:^(TDError *error) {
		completion(error == nil ? nil : [NSError errorWithDomain:@"TGBusinessLocationScreenBridge" code:0 userInfo:nil]);
	}];
}

- (BOOL)deleteRowShownWithAddressText:(NSString *)addressText hasPoint:(BOOL)hasPoint {
	return hasPoint || addressText.length > 0;
}

- (void)setAddressText:(NSString *)value {
	_addressText = value;
}

- (void)setPointOff {
	_hasPoint = NO;
}

- (void)clearLocation {
	_addressText = @"";
	_hasPoint = NO;
	_latitude = 0;
	_longitude = 0;
}

- (void)pickedLocation:(NSDictionary *)value {
	_hasPoint = YES;
	_latitude = [value[@"latitude"] doubleValue];
	_longitude = [value[@"longitude"] doubleValue];
}

@end
