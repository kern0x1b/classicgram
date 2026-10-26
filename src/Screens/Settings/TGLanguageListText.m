#import "TGLanguageListText.h"
#import "TGListStateText.h"
#import "TGLocalization.h"
#import "TGStrings.h"

NSString *TGLanguageListText(BOOL loaded, BOOL failed) {
	return TGListStateText(loaded, failed,
		TGStr_Channel_NotificationLoading(),
		TGStr_Localization_ListLoadFailed(),
		TGStr_Localization_NoLanguagesAvailable());
}
