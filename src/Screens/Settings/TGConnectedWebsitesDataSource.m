#import "TGConnectedWebsitesDataSource.h"
#import "TGConnectedWebsitesItem.h"
#import "TGConnectedWebsitesItemBuilder.h"
#import "TGListLoadFailure.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTableRow.h"
#import "TDLib.h"

@implementation TGConnectedWebsitesDataSource

- (NSString *)headerText {
	return self.websites.count ? TGStr_AuthSessions_LoggedInWithTelegram() : nil;
}

- (NSString *)footerText {
	switch (TGListStatusOfList(self.loaded, self.loadFailed, self.websites.count)) {
		case TGListStatusLoading:
			return TGStr_Channel_NotificationLoading();
		case TGListStatusFailed:
			return TGStr_AuthSessions_ConnectedWebsitesLoadFailed();
		case TGListStatusEmpty:
			return TGStr_AuthSessions_NoConnectedWebsites();
		case TGListStatusRows:
			break;
	}
	return TGStr_AuthSessions_SwipeToDisconnectWebsite();
}

- (BOOL)hasWebsites {
	return self.websites.count > 0;
}

- (NSArray *)siteRows {
	NSMutableArray *rows = [NSMutableArray array];
	for (TDConnectedWebsite *site in self.websites) {
		NSString *botName = self.botNameForUserId ? self.botNameForUserId(site.botUserId) : nil;
		TGConnectedWebsitesItem *item = [TGConnectedWebsitesItemBuilder itemFromSite:site botName:botName];
		TGTableRow *row = [TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"site.%lld", item.siteId]
														  title:item.titleText
													   subtitle:item.detailText
														 action:nil];
		[row styledWithTitleStyle:TGTableTextStyleDefault detailStyle:TGTableTextStyleDefault detailLines:2 disclosed:NO];
		row.removeTitle = TGStr_AuthSessions_LogOut();
		row.removeAction = ^{
			self.onRemove(site);
		};
		[rows addObject:row];
	}
	return rows;
}

- (void)disconnectAllWithCompletion:(void (^)(BOOL success))completion {
	self.onDisconnectAll(completion);
}

@end
