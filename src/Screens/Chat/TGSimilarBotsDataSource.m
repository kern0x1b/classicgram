#import "TGSimilarBotsDataSource.h"
#import "TGTableRow.h"
#import "TGLocalization.h"
#import "TGStrings.h"

@implementation TGSimilarBotsDataSource

- (NSString *)countText {
	if (!self.bots.count)
		return nil;
	NSInteger count = self.total > 0 ? self.total : (NSInteger)self.bots.count;
	return TGStr_Chat_SimilarBotsCount(count);
}

- (NSArray *)botRows {
	NSMutableArray *rows = [NSMutableArray array];
	for (NSDictionary *bot in self.bots) {
		NSString *username = bot[@"username"];
		NSString *name = bot[@"name"];
		if (!name.length)
			name = username;
		if (!name.length)
			name = TGStr_Attachment_Bot();
		int64_t userId = [bot[@"id"] longLongValue];
		NSString *subtitle = username.length ? [NSString stringWithFormat:@"@%@", username] : nil;
		[rows addObject:[TGTableRow avatarRowWithIdentifier:[NSString stringWithFormat:@"bot.%lld", userId]
			title:name
			subtitle:subtitle
			userId:userId
			action:^{
				if (self.onPick)
					self.onPick(bot);
			}]];
	}
	return rows;
}

@end
