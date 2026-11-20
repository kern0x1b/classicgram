#import "TGChatEventsFilterController.h"
#import "TGChatEventsFilterScreen.h"
#import "TGChatEventsOtherViewController.h"
#import "TGChatEventsCategories.h"
#import "TDLib.h"
#import "TGClient.h"
#import "TGClient+ChatState.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTableRow.h"
#import "TGContactsService.h"

@interface TGChatEventsFilterController () <TGChatEventsFilterScreenSource>

@property (nonatomic, strong) NSMutableArray *selection;
@property (nonatomic, strong) NSArray *administrators;
@property (nonatomic, strong) NSMutableArray *userSelection;

@end

@implementation TGChatEventsFilterController

- (instancetype)initWithFilters:(NSArray *)filters
				 administrators:(NSArray *)administrators
						userIds:(NSArray *)userIds {
	__block __weak TGChatEventsFilterController *source = nil;
	self = [super initWithBuilder:^{ return TGChatEventsFilterScreenBuild(source); } style:TGChatEventsFilterScreenStyle()];
	if (!self)
		return nil;
	source = self;
	_selection = filters.count ? [NSMutableArray arrayWithArray:filters]
							   : [NSMutableArray arrayWithArray:TGEventsAllFilters()];
	_administrators = administrators;
	_userSelection = userIds.count ? [NSMutableArray arrayWithArray:userIds]
								   : [NSMutableArray array];
	if (!_userSelection.count) {
		for (TDChatAdministrator *admin in _administrators)
			[_userSelection addObject:@(admin.userId)];
	}
	return self;
}

- (NSArray *)categories {
	return TGEventsMainCategories();
}

- (BOOL)isCategorySelected:(NSDictionary *)category {
	return TGEventsCategorySelected(self.selection, category);
}

- (void)setCategory:(NSDictionary *)category selected:(BOOL)selected {
	TGEventsSetCategorySelected(self.selection, category, selected);
}

- (NSInteger)selectedOtherCount {
	NSInteger count = 0;
	for (NSDictionary *category in TGEventsOtherCategories()) {
		if (TGEventsCategorySelected(self.selection, category))
			count++;
	}
	return count;
}

- (BOOL)allActionsSelected {
	return self.selection.count == TGEventsAllFilters().count;
}

- (TDChatAdministrator *)adminAtIndex:(NSInteger)index {
	if (index < 0 || index >= (NSInteger)self.administrators.count)
		return nil;
	return self.administrators[index];
}

- (NSString *)adminNameAtIndex:(NSInteger)index {
	TDChatAdministrator *admin = [self adminAtIndex:index];
	NSString *name = admin ? [TGContactsService nameForUserId:admin.userId] : nil;
	return name.length ? name : TGStr_ChatEvents_UnknownAdminName();
}

- (NSString *)adminStatusAtIndex:(NSInteger)index {
	TDChatAdministrator *admin = [self adminAtIndex:index];
	if (!admin)
		return TGStr_GroupInfo_LabelAdmin();
	if (admin.customTitle.length)
		return admin.customTitle;
	return admin.isOwner
		? TGStr_GroupInfo_LabelOwner()
		: TGStr_GroupInfo_LabelAdmin();
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[self refreshScreen];
}

- (BOOL)canDone {
	return self.selection.count != 0 && (self.administrators.count == 0 || self.userSelection.count != 0);
}

- (BOOL)hasAdmins {
	return self.administrators.count != 0;
}

- (void)cancelPressed {
	[self dismissModalViewControllerAnimated:YES];
}

- (void)donePressed {
	if (!self.selection.count)
		return;
	if (self.administrators.count && !self.userSelection.count)
		return;
	NSArray *result = nil;
	if (self.selection.count < TGEventsAllFilters().count)
		result = [NSArray arrayWithArray:self.selection];
	NSArray *users = nil;
	if (self.administrators.count && self.userSelection.count && self.userSelection.count < self.administrators.count)
		users = [NSArray arrayWithArray:self.userSelection];
	if (self.completion)
		self.completion(result, users);
	[self dismissModalViewControllerAnimated:YES];
}

- (NSArray *)allRows {
	__weak typeof(self) weakSelf = self;
	TGTableRow *all = [TGTableRow switchRowWithIdentifier:@"all"
													title:TGStr_Channel_AdminLog_TitleAllEvents()
													   on:[self allActionsSelected]
												  changed:^(BOOL on) { [weakSelf allActionsToggled:on]; }];
	return @[ all ];
}

- (void)allActionsToggled:(BOOL)on {
	[self.selection removeAllObjects];
	if (on)
		[self.selection addObjectsFromArray:TGEventsAllFilters()];
	[self refreshScreen];
}

- (NSArray *)categoryRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	NSArray *categories = [self categories];
	for (NSInteger index = 0; index < (NSInteger)categories.count; index++) {
		NSDictionary *category = categories[index];
		TGTableRow *row = [TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"category.%ld", (long)index]
														  title:category[@"title"]
													   subtitle:nil
														 action:nil];
		row = [[row tappedWith:^{ [weakSelf toggleCategory:category]; }] checkedWhen:[self isCategorySelected:category]];
		[rows addObject:row];
	}
	TGTableRow *other = [TGTableRow disclosureRowWithIdentifier:@"otherActions"
														  title:TGStr_ChatEvents_OtherActions()
														 detail:[NSString stringWithFormat:@"%d / %d",
																	(int)[self selectedOtherCount], (int)TGEventsOtherCategories().count]
														 action:^{ [weakSelf openOtherActions]; }];
	[rows addObject:other];
	return rows;
}

- (void)toggleCategory:(NSDictionary *)category {
	[self setCategory:category selected:![self isCategorySelected:category]];
	[self refreshScreen];
}

- (void)openOtherActions {
	TGChatEventsOtherViewController *controller = [[TGChatEventsOtherViewController alloc] initWithSelection:self.selection];
	[self.navigationController pushViewController:controller animated:YES];
}

- (NSArray *)adminRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	TGTableRow *allAdmins = [TGTableRow switchRowWithIdentifier:@"admins.all"
														  title:TGStr_Channel_AdminLogFilter_AdminsAll()
															 on:self.userSelection.count == self.administrators.count
														changed:^(BOOL on) { [weakSelf allAdminsToggled:on]; }];
	[rows addObject:allAdmins];
	for (NSInteger index = 0; index < (NSInteger)self.administrators.count; index++) {
		NSNumber *userId = @([self adminAtIndex:index].userId);
		TGTableRow *row = [TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"admin.%ld", (long)index]
														  title:[self adminNameAtIndex:index]
													   subtitle:[self adminStatusAtIndex:index]
														 action:nil];
		if (userId)
			row = [[row tappedWith:^{ [weakSelf toggleAdmin:userId]; }] checkedWhen:[self.userSelection containsObject:userId]];
		[rows addObject:row];
	}
	return rows;
}

- (void)allAdminsToggled:(BOOL)on {
	[self.userSelection removeAllObjects];
	if (on) {
		for (TDChatAdministrator *admin in self.administrators)
			[self.userSelection addObject:@(admin.userId)];
	}
	[self refreshScreen];
}

- (void)toggleAdmin:(NSNumber *)userId {
	if ([self.userSelection containsObject:userId])
		[self.userSelection removeObject:userId];
	else
		[self.userSelection addObject:userId];
	[self refreshScreen];
}

@end
