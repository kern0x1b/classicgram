#import "TGPublicForwardFields.h"
#import "TGPublicForward.h"
#import "TGStrings.h"

NSString *TGPublicForwardTitle(TGPublicForward *forward) {
	return forward.title.length ? forward.title : TGStr_ChatList_UnnamedChat();
}

NSString *TGPublicForwardViews(TGPublicForward *forward) {
	return TGStr_Stats_RecentPostViews(forward.views);
}
