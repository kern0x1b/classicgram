#import "TGChatDerivation.h"
#import "TDLib.h"
#import "TGChatListDataSource.h"
#import "TGChatListViewControllerInternal.h"
#import "TGChatListHelpers.h"
#import "TGChatListRowData.h"
#import "TGTableRow.h"
#import "TGTableSection.h"
#import "TGLocalization.h"
#import "TGStrings.h"

static TGTableSection *TGChatListSection(NSString *identifier) {
	TGTableSection *section = [TGTableSection sectionWithIdentifier:identifier header:nil footer:nil];
	[section overrideUntitledHeaderHeight:0];
	[section overrideUntitledFooterHeight:0];
	return section;
}

@implementation TGChatListDataSource

- (NSString *)screenTitle {
	return [self.controller defaultTitle];
}

- (NSArray *)sections {
	TGChatListViewController *controller = self.controller;
	if (!controller)
		return @[];
	if (controller.searchResults) {
		TGTableSection *section = TGChatListSection(@"search");
		for (TDChat *chat in controller.searchResults)
			[section addRow:[self rowForChat:chat search:YES]];
		return @[ section ];
	}

	NSMutableArray *sections = [NSMutableArray array];
	NSArray *headers = [controller headerRows];
	if (headers.count) {
		TGTableSection *section = TGChatListSection(@"headers");
		for (NSString *kind in headers)
			[section addRow:[self rowForHeaderKind:kind]];
		[sections addObject:section];
	}

	NSArray *chats = [controller visibleChats];
	NSInteger pinned = 0;
	while (pinned < (NSInteger)chats.count && TGChatIsPinnedInMain(chats[pinned]))
		pinned++;
	NSInteger limit = controller.firstScreenRowLimit > 0
		? controller.firstScreenRowLimit
		: (NSInteger)chats.count;
	if (pinned) {
		TGTableSection *section = TGChatListSection(@"pinned");
		for (NSInteger index = 0; index < MIN(pinned, limit); index++)
			[section addRow:[self rowForChat:chats[index] search:NO]];
		if (pinned >= 2 && chats.count == controller.chats.count) {
			__weak typeof(self) weakSelf = self;
			section.reorderAction = ^(NSInteger from, NSInteger to) {
				[weakSelf.controller reorderPinnedChatFrom:from to:to];
			};
		}
		[sections addObject:section];
	}

	TGTableSection *rest = TGChatListSection(@"chats");
	for (NSInteger index = pinned; index < MIN((NSInteger)chats.count, limit); index++)
		[rest addRow:[self rowForChat:chats[index] search:NO]];
	if (rest.rows.count)
		[sections addObject:rest];
	return sections;
}

- (TGTableRow *)rowForHeaderKind:(NSString *)kind {
	NSString *identifier = [@"header." stringByAppendingString:kind];
	TGTableRow *row = [TGTableRow componentRowWithIdentifier:identifier
													  height:(NSInteger)kRowHeight
														data:[self dataForHeaderKind:kind plain:YES]];
	__weak typeof(self) weakSelf = self;
	return [row tappedWith:^{
		[weakSelf.controller headerRowTapped:kind];
	}];
}

- (TGTableRow *)rowForChat:(TDChat *)chat search:(BOOL)search {
	NSString *identifier = [NSString stringWithFormat:@"chat.%lld", chat.identifier];
	TGTableRow *row = [TGTableRow componentRowWithIdentifier:identifier
													  height:(NSInteger)kRowHeight
														data:[self dataForChat:chat search:search]];
	__weak typeof(self) weakSelf = self;
	row = [row tappedWith:^{
		[weakSelf.controller chatRowTapped:chat];
	}];
	TGChatListViewController *controller = self.controller;
	if (!search && controller.tableView.editing) {
		row.removeTitle = TGChatIsGroup(chat) ? TGStr_PeerInfo_AlertLeaveAction() : TGStr_Common_Delete();
		row.removeAction = ^{
			[weakSelf.controller confirmDeleteChat:chat];
		};
	}
	return row;
}

@end
