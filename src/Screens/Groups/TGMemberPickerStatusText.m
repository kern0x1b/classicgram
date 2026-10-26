#import "TGMemberPickerStatusText.h"

#import "TGLocalization.h"
#import "TGStrings.h"

NSString *TGMemberPickerStatusText(BOOL failed, NSUInteger rowCount) {
	if (rowCount)
		return @"";
	if (failed)
		return TGStr_Contacts_Search_Failed();
	return TGStr_Contacts_Search_NoResults();
}
