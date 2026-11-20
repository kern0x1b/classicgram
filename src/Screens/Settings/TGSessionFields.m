#import "TGSessionFields.h"
#import "TGSessionText.h"
#import "TGDateUtils.h"
#import "TGStrings.h"
#import "TDLib.h"

static NSString *TGSessionLastActiveText(TDSession *session) {
	int32_t stamp = session.lastActiveDate;
	if (stamp <= 0)
		return nil;
	NSDate *date = [NSDate dateWithTimeIntervalSince1970:(NSTimeInterval)stamp];
	NSTimeInterval age = -[date timeIntervalSinceNow];
	if (age < 0)
		age = 0;
	if (age < 60)
		return TGStr_Time_JustNow();
	if (age < 60 * 60 * 12)
		return [TGDateUtils stringForShortTime:stamp];
	return [TGDateUtils stringForShortDate:stamp];
}

NSString *TGSessionTitle(TDSession *session) {
	NSString *application = session.applicationName.length ? session.applicationName : TGStr_AuthSessions_UnknownApplication();
	return TGSessionApplicationText(application, session.applicationVersion);
}

NSString *TGSessionSubtitle(TDSession *session) {
	NSMutableArray *first = [NSMutableArray array];
	if (session.deviceModel.length)
		[first addObject:session.deviceModel];
	NSString *platform = TGSessionPlatformText(session.platform, session.systemVersion);
	if (platform.length)
		[first addObject:platform];

	NSMutableArray *second = [NSMutableArray array];
	if (session.ipAddress.length)
		[second addObject:session.ipAddress];
	if (session.location.length)
		[second addObject:session.location];

	if (session.isCurrent)
		[second addObject:TGStr_Presence_online()];
	else if (session.isUnconfirmed)
		[second addObject:TGStr_AuthSessions_NotConfirmedBadge()];
	else {
		NSString *seen = TGSessionLastActiveText(session);
		if (seen.length)
			[second addObject:seen];
	}

	NSMutableArray *lines = [NSMutableArray array];
	if (first.count)
		[lines addObject:[first componentsJoinedByString:@", "]];
	if (second.count)
		[lines addObject:[second componentsJoinedByString:@" - "]];
	return [lines componentsJoinedByString:@"\n"];
}

BOOL TGSessionUnconfirmed(TDSession *session) {
	return session.isUnconfirmed;
}

BOOL TGSessionConfirmed(TDSession *session) {
	return !session.isUnconfirmed;
}
