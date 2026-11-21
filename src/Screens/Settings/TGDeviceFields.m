#import "TGDeviceFields.h"

static NSString *TGDeviceText(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

NSString *TGDeviceIdentifier(id value) {
	return TGDeviceText(value);
}

NSString *TGDeviceTitle(id value) {
	return TGDeviceText(value);
}

NSString *TGDeviceDetail(id value) {
	return TGDeviceText(value);
}
