#import "TGCallsEmptyText.h"

#import "TGListLoadFailure.h"
#import "TGLocalization.h"
#import "TGStrings.h"

NSString *TGCallsEmptyText(BOOL loaded, BOOL failed, BOOL onlyMissed, NSUInteger rowCount) {
	switch (TGListStatusOfList(loaded, failed, rowCount)) {
		case TGListStatusLoading:
			return @"";
		case TGListStatusFailed:
			return TGStr_Calls_HistoryLoadFailed();
		case TGListStatusEmpty:
			return onlyMissed
				? TGStr_Calls_NoMissedCallsPlacehoder()
				: TGStr_Calls_NoCallsPlaceholder();
		case TGListStatusRows:
			break;
	}
	return @"";
}
