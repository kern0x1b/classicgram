#import "TGQuickReplyShortcutFields.h"
#import "TDLib.h"
#import "TGMessagesDerivation.h"
#import "TGStrings.h"

NSString *TGQuickReplyShortcutTitle(TDQuickReplyShortcut *shortcut) {
	NSString *name = shortcut.name;
	return [NSString stringWithFormat:@"/%@", name.length ? name : @"reply"];
}

NSString *TGQuickReplyShortcutDetail(TDQuickReplyShortcut *shortcut) {
	NSString *preview = TGQuickReplyPreview(shortcut.firstMessage);
	NSInteger count = shortcut.messageCount;
	if (count <= 1)
		return preview;
	NSString *countText = TGStr_ChatList_Search_Messages(count);
	return preview.length
		? [NSString stringWithFormat:@"%@ · %@", preview, countText]
		: countText;
}
