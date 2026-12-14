#import "TGListBackground.h"
#import "TGTheme.h"

UIColor *TGGroupedListBackground(void) {
	return TGGroupedListBackgroundWith([UIImage imageNamed:@"SettingsBackground.png"],
		[[TGTheme shared] listBackgroundColour]);
}
