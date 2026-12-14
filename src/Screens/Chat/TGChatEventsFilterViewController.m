#import "TGChatEventsFilterViewController.h"
#import "TGChatEventsFilterListBridge.h"
#import "TGChatEventsFilterModels.h"
#import "TGChatEventsFilterFields.h"
#import "TGChatEventsOtherViewController.h"
#import "TGChatEventsCategories.h"
#import "TDLib.h"
#import "TGClient.h"
#import "TGClient+ChatState.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGContactsService.h"
#import "UIViewController+TGListPopover.h"

@interface TGChatEventsFilterViewController () <TGChatEventsFilterListHandler>

@property (nonatomic, strong) NSMutableArray *selection;
@property (nonatomic, strong) NSArray *administrators;
@property (nonatomic, strong) NSMutableArray *userSelection;
@property (nonatomic, strong) TGChatEventsFilterListBridge *list;

- (NSDictionary *)rowWithKind:(NSString *)kind title:(NSString *)title detail:(NSString *)detail value:(BOOL)value extra:(NSDictionary *)extra;
- (NSArray *)allRows;
- (NSArray *)categoryRows;
- (NSArray *)adminRows;
- (void)refreshModels;

@end

@implementation TGChatEventsFilterViewController

- (instancetype)initWithFilters:(NSArray *)filters
				 administrators:(NSArray *)administrators
						userIds:(NSArray *)userIds {
	TGChatEventsFilterListBridge *list = [[TGChatEventsFilterListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	self.list = list;
	list.handler = self;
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

- (NSDictionary *)rowWithKind:(NSString *)kind title:(NSString *)title detail:(NSString *)detail value:(BOOL)value extra:(NSDictionary *)extra {
	NSMutableDictionary *row = [NSMutableDictionary dictionary];
	row[@"kind"] = kind;
	if (title.length)
		row[@"title"] = title;
	if (detail.length)
		row[@"detail"] = detail;
	row[@"value"] = @(value);
	if (extra)
		[row addEntriesFromDictionary:extra];
	return row;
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
	[self refreshModels];
}

- (BOOL)canDone {
	return self.selection.count != 0 && (self.administrators.count == 0 || self.userSelection.count != 0);
}

- (BOOL)hasAdmins {
	return self.administrators.count != 0;
}

- (void)cancelPressed {
	[self tg_dismissListControllerAnimated:YES completion:nil];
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
	[self tg_dismissListControllerAnimated:YES completion:nil];
}

- (NSArray *)allRows {
	return @[ [self rowWithKind:@"switch"
						  title:TGStr_Channel_AdminLog_TitleAllEvents()
						 detail:nil
						  value:[self allActionsSelected]
						  extra:nil] ];
}

- (void)allActionsToggled:(BOOL)on {
	[self.selection removeAllObjects];
	if (on)
		[self.selection addObjectsFromArray:TGEventsAllFilters()];
	[self refreshModels];
}

- (NSArray *)categoryRows {
	NSMutableArray *rows = [NSMutableArray array];
	for (NSDictionary *category in [self categories]) {
		[rows addObject:[self rowWithKind:@"check"
									title:category[@"title"]
								   detail:nil
									value:NO
									extra:@{@"category": category}]];
	}
	NSString *detail = [NSString stringWithFormat:@"%d / %d",
		(int)[self selectedOtherCount], (int)TGEventsOtherCategories().count];
	[rows addObject:[self rowWithKind:@"disclosure"
								title:TGStr_ChatEvents_OtherActions()
							   detail:detail
								value:NO
								extra:nil]];
	return rows;
}

- (void)toggleCategory:(NSDictionary *)category {
	[self setCategory:category selected:![self isCategorySelected:category]];
	[self refreshModels];
}

- (void)openOtherActions {
	TGChatEventsOtherViewController *controller = [[TGChatEventsOtherViewController alloc] initWithSelection:self.selection];
	[self.navigationController pushViewController:controller animated:YES];
}

- (NSArray *)adminRows {
	NSMutableArray *rows = [NSMutableArray array];
	[rows addObject:[self rowWithKind:@"switch"
								title:TGStr_Channel_AdminLogFilter_AdminsAll()
							   detail:nil
								value:self.userSelection.count == self.administrators.count
								extra:nil]];
	for (NSInteger index = 0; index < (NSInteger)self.administrators.count; index++) {
		NSNumber *userId = @([self adminAtIndex:index].userId);
		[rows addObject:[self rowWithKind:@"check"
									title:[self adminNameAtIndex:index]
								   detail:[self adminStatusAtIndex:index]
									value:NO
									extra:@{@"userId": userId}]];
	}
	return rows;
}

- (void)allAdminsToggled:(BOOL)on {
	[self.userSelection removeAllObjects];
	if (on) {
		for (TDChatAdministrator *admin in self.administrators)
			[self.userSelection addObject:@(admin.userId)];
	}
	[self refreshModels];
}

- (void)toggleAdmin:(NSNumber *)userId {
	if ([self.userSelection containsObject:userId])
		[self.userSelection removeObject:userId];
	else
		[self.userSelection addObject:userId];
	[self refreshModels];
}

- (void)refreshModels {
	if (!self.isViewLoaded)
		return;
	self.list.allModels = [self allRows];
	self.list.categoriesModels = [self categoryRows];
	self.list.adminsModels = [self adminRows];
	[self refreshScreen];
}

#pragma mark list handler

- (void)loadModelsWithCompletion:(void (^)(TGChatEventsFilterModels *container, NSError *error))completion {
	TGChatEventsFilterModels *container = [[TGChatEventsFilterModels alloc] init];
	container.all = [self allRows];
	container.categories = [self categoryRows];
	container.admins = [self adminRows];
	completion(container, nil);
}

- (void)selectAllModel:(NSDictionary *)model {
}

- (BOOL)isSelectedAllModel:(NSDictionary *)model {
	return NO;
}

- (void)setAllModel:(NSDictionary *)model on:(BOOL)on {
	[self allActionsToggled:on];
}

- (void)selectCategoriesModel:(NSDictionary *)model {
	if (TGChatEventsFilterRowIsDisclosure(model)) {
		[self openOtherActions];
		return;
	}
	NSDictionary *category = model[@"category"];
	if (category)
		[self toggleCategory:category];
}

- (BOOL)isSelectedCategoriesModel:(NSDictionary *)model {
	if (TGChatEventsFilterRowIsDisclosure(model))
		return NO;
	NSDictionary *category = model[@"category"];
	return category ? [self isCategorySelected:category] : NO;
}

- (void)setCategoriesModel:(NSDictionary *)model on:(BOOL)on {
}

- (void)selectAdminsModel:(NSDictionary *)model {
	if (!TGChatEventsFilterRowIsCheck(model))
		return;
	NSNumber *userId = model[@"userId"];
	if (userId)
		[self toggleAdmin:userId];
}

- (BOOL)isSelectedAdminsModel:(NSDictionary *)model {
	if (!TGChatEventsFilterRowIsCheck(model))
		return NO;
	NSNumber *userId = model[@"userId"];
	return userId && [self.userSelection containsObject:userId];
}

- (void)setAdminsModel:(NSDictionary *)model on:(BOOL)on {
	if (TGChatEventsFilterRowIsSwitch(model))
		[self allAdminsToggled:on];
}

@end
