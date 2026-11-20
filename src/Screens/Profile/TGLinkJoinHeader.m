#import "TGLinkJoinHeader.h"
#import "TGStrings.h"

NSString *TGLinkJoinHeaderText(BOOL loaded, NSInteger shown, NSInteger total) {
	if (!loaded)
		return nil;
	if (!shown)
		return TGStr_InviteLink_PeopleJoinedShortNone();
	if (total > shown)
		return TGStr_InviteLink_JoinedShowingLatestFormat((long)total, (long)shown);
	return TGStr_InviteLink_PeopleJoinedShort(total);
}
