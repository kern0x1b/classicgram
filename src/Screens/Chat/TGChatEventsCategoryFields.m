#import "TGChatEventsCategoryFields.h"

NSString *TGChatEventsCategoryTitle(id title) {
	return [title isKindOfClass:[NSString class]] ? title : @"";
}

NSString *TGChatEventsCategorySubtitle(id subtitle) {
	return [subtitle isKindOfClass:[NSString class]] ? subtitle : nil;
}
