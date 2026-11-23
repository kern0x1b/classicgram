#import "TGLinkJoinFields.h"
#import "TGContactsService.h"
#import "TGDateUtils.h"

NSString *TGLinkJoinName(int64_t userId) {
	return [TGContactsService nameForUserId:userId];
}

NSString *TGLinkJoinDate(int32_t seconds) {
	if (seconds <= 0)
		return @"";
	return [TGDateUtils stringForFullDateAndTime:(int)seconds];
}
