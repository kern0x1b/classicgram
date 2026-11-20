#import "TGConnectedWebsiteFields.h"
#import "TGListLoadFailure.h"
#import "TGLocalization.h"
#import "TGStrings.h"

NSString *TGConnectedWebsiteHeaderText(NSUInteger siteCount) {
	return siteCount ? TGStr_AuthSessions_LoggedInWithTelegram() : nil;
}

NSString *TGConnectedWebsiteFooterText(BOOL loaded, BOOL failed, NSUInteger siteCount) {
	switch (TGListStatusOfList(loaded, failed, siteCount)) {
		case TGListStatusLoading:
			return TGStr_Channel_NotificationLoading();
		case TGListStatusFailed:
			return TGStr_AuthSessions_ConnectedWebsitesLoadFailed();
		case TGListStatusEmpty:
			return TGStr_AuthSessions_NoConnectedWebsites();
		case TGListStatusRows:
			break;
	}
	return TGStr_AuthSessions_SwipeToDisconnectWebsite();
}
