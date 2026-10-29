#import "TGLiveLocationRehydration.h"
#import "TGLiveLocationExpiry.h"
#import "TGMessagePresentation.h"
#import "TDLib.h"

int64_t TGOwnActiveLiveLocationMessageId(NSArray<TGMessagePresentation *> *messages, NSTimeInterval now) {
	int64_t bestMessageId = 0;
	double bestDate = -1;
	for (TGMessagePresentation *m in messages) {
		if (![m.flat[@"kind"] isEqualToString:@"messageLiveLocation"])
			continue;
		if (![m.flat[@"outgoing"] boolValue])
			continue;
		if (TGLiveLocationHasExpired([m.flat[@"livePeriod"] integerValue], [m.flat[@"liveExpiresAt"] doubleValue], now))
			continue;
		double date = [m.flat[@"date"] doubleValue];
		if (bestMessageId != 0 && date <= bestDate)
			continue;
		bestMessageId = m.message.identifier;
		bestDate = date;
	}
	return bestMessageId;
}
