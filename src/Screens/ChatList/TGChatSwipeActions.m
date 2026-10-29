#import "TGChatSwipeActions.h"
#import "TDLib.h"

NSArray *TGChatSwipeActionKinds(TDChat *chat,
	BOOL muted,
	BOOL showingSearchResults,
	BOOL multiSelecting,
	BOOL showingArchive) {
	if (showingSearchResults || multiSelecting)
		return nil;
	if (!chat.identifier)
		return nil;

	NSString *mute = muted ? @"unmute" : @"mute";
	NSString *archive = showingArchive ? @"unarchive" : @"archive";
	return @[ mute, archive, @"delete" ];
}
