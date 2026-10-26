#import "TGStoryViewersFooter.h"

#import "TGListLoadFailure.h"
#import "TGLocalization.h"
#import "TGStrings.h"

NSString *TGStoryViewersFooterText(BOOL loaded, BOOL failed, NSUInteger rowCount) {
	switch (TGListStatusOfList(loaded, failed, rowCount)) {
		case TGListStatusLoading:
			return TGStr_Channel_NotificationLoading();
		case TGListStatusFailed:
			return TGStr_Story_Viewers_LoadFailed();
		case TGListStatusEmpty:
			return TGStr_Story_Viewers_Empty();
		case TGListStatusRows:
			break;
	}
	return @"";
}
