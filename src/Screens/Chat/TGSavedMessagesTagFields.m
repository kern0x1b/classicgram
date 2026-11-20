#import "TGSavedMessagesTagFields.h"
#import "TGSavedMessagesTagRow.h"
#import "TGCustomEmojiCache.h"
#import "TGStrings.h"

NSString *TGSavedMessagesTagGlyph(TGSavedMessagesTagRow *row) {
	return row.customEmojiId ? @"" : row.key;
}

UIImage *TGSavedMessagesTagGlyphImage(TGSavedMessagesTagRow *row) {
	if (!row.customEmojiId)
		return nil;
	UIImage *image = TGCustomEmojiCachedImage((long long)row.customEmojiId);
	if (!image)
		TGCustomEmojiRequestImage((long long)row.customEmojiId);
	return image;
}

NSString *TGSavedMessagesTagTitle(TGSavedMessagesTagRow *row) {
	if (row.label.length)
		return row.label;
	if (row.customEmojiId)
		return TGStr_VoiceOver_MessageSelectionButtonTag();
	return row.key;
}

NSString *TGSavedMessagesTagSubtitle(TGSavedMessagesTagRow *row) {
	return TGStr_ChatList_Search_Messages(row.count);
}

NSString *TGSavedMessagesTagBadge(TGSavedMessagesTagRow *row) {
	if (row.count < 1000)
		return [NSString stringWithFormat:@"%d", (int)row.count];
	if (row.count < 1000000)
		return [NSString stringWithFormat:@"%dK", (int)(row.count / 1000)];
	return [NSString stringWithFormat:@"%dM", (int)(row.count / 1000000)];
}
