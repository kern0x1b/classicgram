#import "TGScheduledMessageFields.h"
#import "TGMessageModel.h"
#import "TGDateUtils.h"
#import "TGStrings.h"
#import "TGLocalization.h"

NSString *TGScheduledMessageIdentifier(NSDictionary *message) {
	return [NSString stringWithFormat:@"scheduled.%lld", TGMessageModel(message).identifier];
}

NSString *TGScheduledMessageStamp(NSDictionary *message) {
	double when = [message[@"sendDate"] isKindOfClass:[NSNumber class]]
		? [message[@"sendDate"] doubleValue]
		: 0;
	if (when <= 0)
		return TGStr_ScheduledMessages_ScheduledOnline();
	return [TGDateUtils stringForFullDateAndTime:(int)when];
}

NSString *TGScheduledMessagePreview(id preview) {
	return [preview isKindOfClass:[NSString class]] && [preview length] ? preview : nil;
}
