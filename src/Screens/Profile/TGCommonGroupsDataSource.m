#import "TGCommonGroupsDataSource.h"
#import "TGTableRow.h"
#import "TGProfileStyle.h"
#import "TGListLoadFailure.h"

@implementation TGCommonGroupsDataSource

- (BOOL)isLoading {
	return !self.loaded;
}

- (BOOL)loadFailedNotice {
	return TGListShowsLoadFailureNotice(self.loadFailed, self.chats.count);
}

- (NSArray *)chatRows {
	NSMutableArray *rows = [NSMutableArray array];
	for (id raw in self.chats) {
		NSDictionary *chat = [raw isKindOfClass:[NSDictionary class]] ? raw : @{};
		int64_t chatId = TGProfileInt64(chat[@"id"]);
		NSString *title = TGProfileText(chat[@"title"]) ?: @"";
		[rows addObject:[TGTableRow chatAvatarRowWithIdentifier:[NSString stringWithFormat:@"common.%lld", chatId]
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
