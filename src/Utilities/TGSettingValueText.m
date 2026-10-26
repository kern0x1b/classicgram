#import "TGSettingValueText.h"

#import "TGLocalization.h"
#import "TGStrings.h"

NSString *TGSettingValueText(BOOL loaded, BOOL failed, NSString *value) {
	if (failed)
		return TGStr_Settings_ValueUnavailable();
	if (!loaded)
		return @"...";
	return [value isKindOfClass:[NSString class]] ? value : @"";
}
