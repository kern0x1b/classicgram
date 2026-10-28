#import "TGArchiveChatListSettings.h"
#import "TDArchiveChatListSettings.h"

TDArchiveChatListSettings *TGArchiveChatListSettingsWithFlag(TDArchiveChatListSettings *current, TGArchiveChatListFlag flag, BOOL on) {
	return [[TDArchiveChatListSettings alloc]
		initWithArchiveAndMuteNewChatsFromUnknownUsers:flag == TGArchiveChatListFlagUnknownSenders ? on : current.archiveAndMuteNewChatsFromUnknownUsers
			keepUnmutedChatsArchived:flag == TGArchiveChatListFlagUnmutedChats ? on : current.keepUnmutedChatsArchived
		keepChatsFromFoldersArchived:flag == TGArchiveChatListFlagFolderChats ? on : current.keepChatsFromFoldersArchived];
}
