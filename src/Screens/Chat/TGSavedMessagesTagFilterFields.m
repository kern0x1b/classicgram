#import "TGSavedMessagesTagFilterFields.h"
#import "TGMessageModel.h"
#import "TGDateUtils.h"
#import "TGStrings.h"

NSString *TGSavedTagFilterTitle(TDMessage *message) {
	NSString *text = TGSavedPreview(message);
	if (![text isKindOfClass:[NSString class]] || !text.length)
		text = TGStr_SharedMedia_CategoryMedia();
	return text;
}

NSString *TGSavedTagFilterSubtitle(TDMessage *message) {
	int date = message.date;
	return date ? [TGDateUtils stringForMessageListDate:date] : nil;
}
