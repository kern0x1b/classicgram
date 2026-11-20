#import "TGChatThemeFields.h"
#import "TGStrings.h"

NSString *TGChatThemeTitle(NSString *name) {
	return name.length ? name : TGStr_Conversation_Theme_NoTheme();
}

NSString *TGChatThemeSubtitle(NSString *name) {
	(void)name;
	return nil;
}

BOOL TGChatThemeIsNone(NSString *name) {
	return !name.length;
}

BOOL TGChatThemeIsNamed(NSString *name) {
	return name.length > 0;
}
