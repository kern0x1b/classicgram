#import "TGSoundFields.h"
#import "TDLib.h"
#import "TGStrings.h"

static NSString *TGSoundDurationText(double seconds) {
	long long total = (long long)seconds;
	if (total <= 0)
		return TGStr_Settings_DurationNone();
	if (total < 60)
		return TGStr_GroupInfo_SlowmodeSeconds((long)total);
	if (total < 3600)
		return [NSString stringWithFormat:@"%@ %@",
			TGStr_GroupInfo_SlowmodeMinutes((long)(total / 60)),
			TGStr_GroupInfo_SlowmodeSeconds((long)(total % 60))];
	return [NSString stringWithFormat:@"%@ %@",
		TGStr_GroupInfo_SlowmodeHours((long)(total / 3600)),
		TGStr_GroupInfo_SlowmodeMinutes((long)((total % 3600) / 60))];
}

NSString *TGSoundTitle(TDNotificationSound *sound) {
	return sound.title.length ? sound.title : TGStr_GroupInfo_Sound();
}

NSString *TGSoundDuration(TDNotificationSound *sound) {
	return TGSoundDurationText(sound.duration);
}
