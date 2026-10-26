#import "TGSimilarChannelsDataSource.h"
#import "TGTableRow.h"
#import "TGProfileStyle.h"
#import "TGLocalization.h"
#import "TGStrings.h"

@implementation TGSimilarChannelsDataSource

- (NSInteger)shownCount {
	return MAX(self.total, (NSInteger)self.chats.count);
}

- (NSArray *)chatRows {
	NSMutableArray *rows = [NSMutableArray array];
	for (NSDictionary *chat in self.chats) {
		int64_t chatId = TGProfileInt64(chat[@"id"]);
		NSString *title = TGProfileText(chat[@"title"]) ?: TGStr_Channel_Setup_Title();
		[rows addObject:[TGTableRow chatAvatarRowWithIdentifier:[NSString stringWithFormat:@"similar.%lld", chatId]
			title:title
			subtitle:nil
			chatId:chatId
			action:^{
				if (self.onPick)
					self.onPick(chat);
			}]];
	}
	return rows;
}

@end
