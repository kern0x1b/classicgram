#import "TGChatEventsSpamFields.h"
#import "TGChatEventsFields.h"
#import "TGDateUtils.h"
#import "TGStrings.h"

NSString *TGChatEventsSpamTitle(id entry) {
	NSString *name = TGEventsText(entry, @"name");
	return name.length ? name : TGStr_Premium_GiftedTitle_Someone();
}

NSString *TGChatEventsSpamSubtitle(id entry) {
	NSString *summary = TGEventsText(entry, @"text");
	return [NSString stringWithFormat:@"%@ · %@",
		[TGDateUtils stringForShortTime:TGEventsInt(entry, @"date")],
		summary.length ? summary : TGStr_ChatEvents_MessageRemoved()];
}

BOOL TGChatEventsSpamIsReportable(id entry) {
	return TGEventsNumber(entry, @"messageId").longLongValue != 0;
}

BOOL TGChatEventsSpamIsPlain(id entry) {
	return !TGChatEventsSpamIsReportable(entry);
}
