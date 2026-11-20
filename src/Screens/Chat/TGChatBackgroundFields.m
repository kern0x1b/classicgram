#import "TGChatBackgroundFields.h"
#import <UIKit/UIKit.h>

NSString *TGChatBackgroundIdentifier(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

NSString *TGChatBackgroundTitle(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

UIImage *TGChatBackgroundImage(id value) {
	return [value isKindOfClass:[UIImage class]] ? value : nil;
}

BOOL TGChatBackgroundChecked(id value) {
	return [value isKindOfClass:[NSNumber class]] ? [value boolValue] : NO;
}
