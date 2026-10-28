#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@class TDArchiveChatListSettings;

typedef NS_ENUM(NSInteger, TGArchiveChatListFlag) {
	TGArchiveChatListFlagUnknownSenders = 0,
	TGArchiveChatListFlagUnmutedChats,
	TGArchiveChatListFlagFolderChats,
};

TDArchiveChatListSettings *TGArchiveChatListSettingsWithFlag(TDArchiveChatListSettings *current, TGArchiveChatListFlag flag, BOOL on);

NS_ASSUME_NONNULL_END
