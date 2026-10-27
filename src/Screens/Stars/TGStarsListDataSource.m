#import "TGStarsListDataSource.h"
#import "TGStarsListViewController.h"
#import "TGStarsListScreen.h"
#import "TGTableBadgeRowData.h"
#import "TGTableRow.h"

static const CGFloat kStarsListBadgeRowHeight = 51;

@implementation TGStarsListDataSource

- (NSString *)listTitle {
	return self.controller.title;
}

- (NSArray *)tabTitles {
	return self.controller.tabTitles;
}

- (NSInteger)selectedTab {
	return self.controller.selectedTabIndex;
}

- (void)selectTab:(NSInteger)value {
	if (value == self.controller.selectedTabIndex)
		return;
	self.controller.selectedTabIndex = value;
	if (self.controller.onTabSelected)
		self.controller.onTabSelected(value);
}

- (NSString *)commentText {
	return self.controller.comment;
}

- (BOOL)isLoading {
	return self.controller.loading;
}

- (NSString *)emptyText {
	return self.controller.emptyText;
}

- (BOOL)hasMoreRows {
	return self.controller.moreAvailable;
}

- (void)loadMoreRows {
	TGStarsListViewController *controller = self.controller;
	if (controller.loading || !controller.loadMoreBlock)
		return;
	controller.loading = YES;
	[controller refreshScreen];
	controller.loadMoreBlock();
}

- (NSArray *)listRows {
	NSMutableArray *result = [NSMutableArray array];
	NSUInteger index = 0;
	for (NSDictionary *row in self.controller.rows) {
		[result addObject:[self rowFromDictionary:row index:index]];
		index++;
	}
	return result;
}

- (TGTableRow *)rowFromDictionary:(NSDictionary *)row index:(NSUInteger)index {
	NSString *identifier = [NSString stringWithFormat:@"stars.row.%lu", (unsigned long)index];
	NSString *title = row[@"title"];
	NSString *subtitle = row[@"subtitle"];
	NSString *value = row[@"value"];
	NSString *badge = row[@"badge"];
	BOOL destructive = [row[@"destructive"] boolValue];
	dispatch_block_t block = row[@"block"];

	if (badge.length) {
		TGTableRow *badgeRow = [TGTableRow componentRowWithIdentifier:identifier
															   height:kStarsListBadgeRowHeight
																 data:[TGTableBadgeRowData dataWithTitle:title
																								   badge:badge
																								  detail:subtitle
																							 destructive:destructive]];
		return block ? [badgeRow tappedWith:block] : badgeRow;
	}
	if (subtitle.length) {
		TGTableRow *subtitleRow = [TGTableRow subtitleRowWithIdentifier:identifier title:title subtitle:subtitle action:block];
		return destructive ? [subtitleRow destructiveTitleWhen:YES] : subtitleRow;
	}
	if (block) {
		TGTableRow *tappable = value.length
			? [TGTableRow valueRowWithIdentifier:identifier title:title detail:value copyable:NO]
			: [TGTableRow disclosureRowWithIdentifier:identifier title:title detail:nil action:block];
		if (value.length)
			tappable = [tappable tappedWith:block];
		return destructive ? [tappable destructiveTitleWhen:YES] : tappable;
	}
	TGTableRow *plain = [TGTableRow valueRowWithIdentifier:identifier title:title detail:value copyable:NO];
	return destructive ? [plain destructiveTitleWhen:YES] : plain;
}

@end
