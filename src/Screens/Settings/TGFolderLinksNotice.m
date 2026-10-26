#import "TGFolderLinksNotice.h"

#import "TGListLoadFailure.h"
#import "TGLocalization.h"
#import "TGStrings.h"

NSString *TGFolderLinksNoticeText(BOOL failed, NSUInteger knownLinkCount) {
	if (!TGListShowsLoadFailureNotice(failed, knownLinkCount))
		return @"";
	return TGStr_ChatListFilter_LinksLoadFailed();
}
