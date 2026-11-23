#import "TGChatEventsFilterFields.h"
#import "TGChatEventsFields.h"

NSString *TGChatEventsFilterRowTitle(NSDictionary *row) {
	return TGEventsText(row, @"title");
}

NSString *TGChatEventsFilterRowDetail(NSDictionary *row) {
	return TGEventsText(row, @"detail");
}

BOOL TGChatEventsFilterRowValue(NSDictionary *row) {
	return TGEventsNumber(row, @"value").boolValue;
}

BOOL TGChatEventsFilterRowIsSwitch(NSDictionary *row) {
	return [TGEventsText(row, @"kind") isEqualToString:@"switch"];
}

BOOL TGChatEventsFilterRowIsDisclosure(NSDictionary *row) {
	return [TGEventsText(row, @"kind") isEqualToString:@"disclosure"];
}

BOOL TGChatEventsFilterRowIsCheck(NSDictionary *row) {
	return [TGEventsText(row, @"kind") isEqualToString:@"check"];
}
