#import "TGCallsDetailFields.h"
#import "TGCallHistoryItem.h"
#import "TGCallsRowText.h"
#import "TGDateUtils.h"
#import "TGIcons.h"

NSString *TGCallsDetailCallTitle(TGCallHistoryItem *call) {
	return TGCallsSubtitleText(call);
}

NSString *TGCallsDetailCallDate(TGCallHistoryItem *call) {
	return [TGDateUtils stringForMessageListDate:call.date];
}

UIImage *TGCallsDetailCallImage(TGCallHistoryItem *call) {
	return [TGIcons callArrowOutgoing:call.outgoing missed:call.wasMissedByMe];
}

BOOL TGCallsDetailCallMissed(TGCallHistoryItem *call) {
	return call.wasMissedByMe;
}

BOOL TGCallsDetailCallAnswered(TGCallHistoryItem *call) {
	return !call.wasMissedByMe;
}
