#import "TGChatListArchiveVisibility.h"
#import "TGPreferences.h"

BOOL TGArchiveHiddenByDefault(void) {
	return [TGPreferences archiveHiddenByDefault];
}

void TGSetArchiveHiddenByDefault(BOOL hidden) {
	[TGPreferences setArchiveHiddenByDefault:hidden];
}
