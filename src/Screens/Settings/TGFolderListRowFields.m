#import "TGFolderListRowFields.h"
#import "TGFolderListRow.h"
#import "TGFolderSupport.h"
#import "TGStrings.h"

static NSString *TGFolderListFolderTitle(TGFolderListRow *row) {
	NSString *title = row.name.length ? row.name : TGStr_ChatListFolder_DefaultTitle();
	NSString *glyph = [TGFolderSupport glyphForIconName:row.icon];
	return glyph.length ? [NSString stringWithFormat:@"%@  %@", glyph, title] : title;
}

NSString *TGFolderListRowTitle(TGFolderListRow *row) {
	switch (row.kind) {
		case TGFolderListRowKindAll:
			return TGStr_HashtagSearch_AllChats();
		case TGFolderListRowKindNew:
			return TGStr_ChatListFolderSettings_NewFolder();
		case TGFolderListRowKindTags:
			return TGStr_Premium_FolderTags();
		case TGFolderListRowKindFolder:
		case TGFolderListRowKindRecommended:
			return TGFolderListFolderTitle(row);
	}
	return nil;
}

NSString *TGFolderListRowDetail(TGFolderListRow *row) {
	switch (row.kind) {
		case TGFolderListRowKindFolder:
			return row.count ? TGStr_FolderLinkPreview_TextAddChatsCount(row.count.integerValue) : nil;
		case TGFolderListRowKindRecommended:
			return TGStr_Contacts_AddContact();
		case TGFolderListRowKindAll:
		case TGFolderListRowKindNew:
		case TGFolderListRowKindTags:
			return nil;
	}
	return nil;
}
