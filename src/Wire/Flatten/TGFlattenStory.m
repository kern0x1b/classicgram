#import "TGFlattenStory.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDCanPostStoryResult.h"
#import "TGFlattenValues.h"

NSString *TGStoryLimitReason(NSString *type) {
	switch (TDCanPostStoryResultKindForTypeName(type)) {
		case TDCanPostStoryResultKindCanPostStoryResultPremiumNeeded:
			return TGStr_Story_PostError_PremiumNeeded();
		case TDCanPostStoryResultKindCanPostStoryResultBoostNeeded:
			return TGStr_Story_PostError_BoostNeeded();
		case TDCanPostStoryResultKindCanPostStoryResultActiveStoryLimitExceeded:
			return TGStr_Story_PostError_ActiveLimitExceeded();
		case TDCanPostStoryResultKindCanPostStoryResultWeeklyLimitExceeded:
			return TGStr_Story_PostError_WeeklyLimitReached();
		case TDCanPostStoryResultKindCanPostStoryResultMonthlyLimitExceeded:
			return TGStr_Story_PostError_MonthlyLimitReached();
		case TDCanPostStoryResultKindCanPostStoryResultLiveStoryIsActive:
			return TGStr_Story_PostError_LiveStoryActive();
		default:
			return TGStr_Story_PostError_CannotPostNow();
	}
}

static NSString *TGStoryFloodWaitDurationText(NSInteger seconds) {
	if (seconds > 3600)
		return [NSString stringWithFormat:@"%ld hours", (long)(seconds / 3600)];
	if (seconds > 60)
		return [NSString stringWithFormat:@"%ld minutes", (long)(seconds / 60)];
	return [NSString stringWithFormat:@"%ld seconds", (long)seconds];
}

NSString *TGStoryErrorText(NSString *message) {
	if (!TGFlattenLength(message))
		return TGStr_Stories_TheStoryCouldNotBePosted();

	if ([message hasPrefix:@"FLOOD_WAIT_"]) {
		NSInteger seconds = TGFlattenInteger([message substringFromIndex:11]);
		return TGStr_Story_PostError_TooManyAttemptsFormat(TGStoryFloodWaitDurationText(seconds));
	}
	if ([message hasPrefix:@"STORY_SEND_FLOOD_WEEKLY_"])
		return TGStr_Story_PostError_WeeklyLimitReached();
	if ([message hasPrefix:@"STORY_SEND_FLOOD_MONTHLY_"])
		return TGStr_Story_PostError_MonthlyLimitReached();
	if ([TGFlattenStringOf(message) isEqualToString:@"STORIES_TOO_MUCH"])
		return TGStr_Story_PostError_ActiveLimitExceeded();
	if ([TGFlattenStringOf(message) isEqualToString:@"PREMIUM_ACCOUNT_REQUIRED"])
		return TGStr_Story_PostError_PremiumAccountRequired();
	if ([TGFlattenStringOf(message) isEqualToString:@"STORY_PERIOD_INVALID"])
		return TGStr_Story_PostError_PeriodInvalid();
	if ([TGFlattenStringOf(message) isEqualToString:@"BOOSTS_REQUIRED"])
		return TGStr_Story_PostError_BoostNeeded();
	if ([TGFlattenStringOf(message) isEqualToString:@"CHAT_ADMIN_REQUIRED"] ||
		[TGFlattenStringOf(message) isEqualToString:@"CHAT_WRITE_FORBIDDEN"])
		return TGStr_Story_PostError_NotAllowed();
	if ([TGFlattenStringOf(message) isEqualToString:@"MEDIA_EMPTY"] ||
		[TGFlattenStringOf(message) isEqualToString:@"PHOTO_INVALID_DIMENSIONS"] ||
		[TGFlattenStringOf(message) isEqualToString:@"PHOTO_EXT_INVALID"])
		return TGStr_Story_PostError_PhotoRejected();
	if ([TGFlattenStringOf(message) isEqualToString:@"VIDEO_FILE_INVALID"] ||
		[message hasPrefix:@"VIDEO_"])
		return TGStr_Story_PostError_VideoRejected();
	if ([TGFlattenStringOf(message) isEqualToString:@"Request timeout"] ||
		[TGFlattenStringOf(message) isEqualToString:@"Request aborted"])
		return TGStr_Story_PostError_ConnectionDropped();
	return message;
}
