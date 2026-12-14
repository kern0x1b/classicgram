#import "TGChatFolderDerivation.h"
#import "TDLib.h"

NSString *TGChatFolderTitle(TDChatFolderInfo *folder) {
	return folder.name.text.text ?: @"";
}
