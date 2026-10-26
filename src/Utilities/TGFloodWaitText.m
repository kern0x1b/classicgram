#import "TGFloodWaitText.h"
#import "TGLocalization.h"
#import "TGStrings.h"

NSString *TGFloodWaitNoticeText(NSInteger seconds) {
	if (seconds <= 0)
		return nil;
	if (seconds < 60)
		return TGStr_FloodWait_Seconds(seconds);
	NSInteger minutes = (seconds + 59) / 60;
	return TGStr_FloodWait_Minutes(minutes);
}
