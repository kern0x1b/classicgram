#import "TGHiddenStoriesDataSource.h"
#import "TGTableRow.h"
#import "TGStrings.h"
#import "TGClient.h"
#import "TGClient+Stories.h"

@implementation TGHiddenStoriesDataSource

- (BOOL)isLoading {
	return !self.loaded;
}

- (NSArray *)posterRows {
	NSMutableArray *rows = [NSMutableArray array];
	for (NSDictionary *poster in self.posters) {
		id name = poster[@"name"];
		NSString *title = [name isKindOfClass:[NSString class]] ? name : TGStr_User_DeletedAccount();
		NSString *identifier = [NSString stringWithFormat:@"hidden.%lld", [poster[@"id"] longLongValue]];
		[rows addObject:[[TGTableRow subtitleRowWithIdentifier:identifier
			title:title
			subtitle:nil
			action:nil] styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:NO]];
	}
	return rows;
}

- (void)unhidePosterAt:(NSInteger)index {
	if (index < 0 || (NSUInteger)index >= self.posters.count)
		return;
	NSDictionary *poster = self.posters[(NSUInteger)index];
	id posterId = poster[@"id"];
	if (![posterId isKindOfClass:[NSNumber class]])
		return;
	BOOL posterIsChat = [poster[@"isChat"] boolValue];
	[self.posters removeObjectAtIndex:(NSUInteger)index];
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] setStorySender:[posterId longLongValue]
							   isChat:posterIsChat
						storiesHidden:NO
						   completion:^(TDError *error) {
		if (error == nil)
			return;
		TGHiddenStoriesDataSource *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf.posters insertObject:poster atIndex:MIN((NSUInteger)index, strongSelf.posters.count)];
		if (strongSelf.onUnhideFailed)
			strongSelf.onUnhideFailed();
	}];
}

@end
