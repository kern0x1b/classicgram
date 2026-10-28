#import <Foundation/Foundation.h>
#import "TDFileType.h"

@class TDStorageStatistics;
@class TDStorageStatisticsByChat;

NSDictionary *TGStorageSizesByFileTypeAcrossChats(NSArray *chats);
NSArray *TGStorageLargestChats(NSArray *chats, NSInteger limit);
TDStorageStatisticsByChat *TGStorageChatUsage(TDStorageStatistics *statistics, int64_t chatId);
long long TGStorageChatUsageBytes(TDStorageStatistics *statistics, int64_t chatId);
NSInteger TGStorageChatUsageFiles(TDStorageStatistics *statistics, int64_t chatId);
