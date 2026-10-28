#import "TGCallsRowText.h"
#import "TGCallHistoryItem.h"
#import "TGTheme.h"
#import "TGStringTruncation.h"
#import "TGDurationText.h"
#import "TGLocalization.h"
#import "TGStrings.h"

UIColor *TGCallsMissedColour(void) {
	return [[TGTheme shared] groupedDestructiveColour];
}

NSString *TGCallsDurationText(NSInteger seconds) {
	if (seconds <= 0)
		return @"";
	return TGDurationText(seconds);
}

NSString *TGCallsKindText(TGCallHistoryItem *call) {
	BOOL outgoing = call.outgoing;
	BOOL video = call.video;

	if (call.wasMissedByMe)
		return video ? TGStr_Notification_VideoCallMissed()
					 : TGStr_Notification_CallMissed();
	return outgoing ? (video ? TGStr_Notification_VideoCallOutgoing()
								: TGStr_Notification_CallOutgoing())
					: (video ? TGStr_Notification_VideoCallIncoming()
								: TGStr_Notification_CallIncoming());
}

NSString *TGCallsSubtitleText(TGCallHistoryItem *call) {
	NSString *kind = TGCallsKindText(call);
	NSString *duration = TGCallsDurationText(call.duration);
	if (!duration.length)
		return kind;
	return [NSString stringWithFormat:@"%@ (%@)", kind, duration];
}

NSString *TGCallsInitials(NSString *name) {
	NSString *trimmed = [name stringByTrimmingCharactersInSet:
			[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if (!trimmed.length)
		return @"?";
	return [TGSafeFirstCharacter(trimmed) uppercaseString];
}

NSString *TGCallsDisplayName(NSString *name) {
	if (name.length)
		return name;
	return TGStr_Contacts_UnknownName();
}
