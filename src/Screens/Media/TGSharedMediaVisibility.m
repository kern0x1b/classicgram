#import "TGSharedMediaVisibility.h"

#import "TGDisappearingMedia.h"
#import "TDMessageContent.h"

BOOL TGSharedMediaShowsContent(NSDictionary *content) {
	if (![content isKindOfClass:[NSDictionary class]])
		return NO;
	return !TGMediaContentDisappears([TDMessageContent objectWithJSON:content]);
}

BOOL TGSharedMediaShowsMessage(NSDictionary *message) {
	if (![message isKindOfClass:[NSDictionary class]])
		return NO;
	if (![message[@"content"] isKindOfClass:[NSDictionary class]])
		return NO;
	return !TGMessageDisappears(message);
}
