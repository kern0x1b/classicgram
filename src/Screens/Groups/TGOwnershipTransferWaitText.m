#import "TGOwnershipTransferWaitText.h"
#import "TGLocalization.h"
#import "TGStrings.h"

NSString *TGOwnershipTransferRetryDurationText(NSInteger retryAfterSeconds) {
	NSInteger seconds = MAX(retryAfterSeconds, (NSInteger)1);
	if (seconds < 60)
		return TGStr_MessageTimer_Seconds(seconds);
	if (seconds < 3600)
		return TGStr_MessageTimer_Minutes(seconds / 60);
	if (seconds < 86400)
		return TGStr_MessageTimer_Hours(seconds / 3600);
	return TGStr_MessageTimer_Days(seconds / 86400);
}
