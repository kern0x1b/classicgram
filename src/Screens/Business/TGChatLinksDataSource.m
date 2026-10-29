#import "TGChatLinksDataSource.h"
#import "TGTableRow.h"
#import "TGStrings.h"
#import "TDLib.h"

@implementation TGChatLinksDataSource

- (BOOL)isLoading {
	return !self.loaded;
}

- (void)createLink {
	if (self.links.count >= (NSUInteger)self.linkLimit) {
		if (self.onLimitReached)
			self.onLimitReached();
		return;
	}
	if (self.onCreate)
		self.onCreate();
}

- (NSArray *)linkRows {
	NSMutableArray *rows = [NSMutableArray array];
	__weak typeof(self) weakSelf = self;
	[self.links enumerateObjectsUsingBlock:^(TDBusinessChatLink *link, NSUInteger index, BOOL *stop) {
		NSString *address = link.link;
		NSString *title = link.title;
		NSString *text = link.text.text;
		NSInteger views = link.viewCount;
		NSString *clicksText = views == 0
			? TGStr_Business_Links_ItemNoClicks()
			: TGStr_Business_Links_ItemClickCount(views);
		NSString *subtitle = [NSString stringWithFormat:@"%@ · %@", text.length ? text : address, clicksText];
		NSString *identifier = [NSString stringWithFormat:@"chatLink.%@", address];
		NSInteger position = (NSInteger)index;
		TGTableRow *row = [TGTableRow subtitleRowWithIdentifier:identifier
			title:title.length ? title : address
			subtitle:subtitle
			action:^{
				TGChatLinksDataSource *strongSelf = weakSelf;
				if (strongSelf.onLinkTapped)
					strongSelf.onLinkTapped(position);
			}];
		[rows addObject:[row styledWithTitleStyle:TGTableTextStyleBold17
									  detailStyle:TGTableTextStyleSystem
									  detailLines:1
									   disclosed:YES]];
	}];
	return rows;
}

- (void)deleteLinkAt:(NSInteger)value {
	if (value < 0 || (NSUInteger)value >= self.links.count)
		return;
	NSMutableArray *remaining = [self.links mutableCopy];
	TDBusinessChatLink *link = remaining[(NSUInteger)value];
	[remaining removeObjectAtIndex:(NSUInteger)value];
	self.links = remaining;
	if (self.onDelete)
		self.onDelete(link);
}

@end
