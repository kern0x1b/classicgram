#import "TGChatEventsFilterController.h"
#import "TGChatEventsFilterScreen.h"
#import "TGChatEventsOtherScreen.h"
#import "TGChatEventsFields.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTableRow.h"

static NSArray *TGEventsAllFilters(void) {
	static NSArray *filters = nil;
	if (!filters) {
		filters = [NSArray arrayWithObjects:
				@"messageEdits", @"messageDeletions", @"messagePins",
			@"memberJoins", @"memberLeaves", @"memberInvites",
			@"memberPromotions", @"memberRestrictions", @"memberTagChanges",
			@"infoChanges", @"settingChanges", @"inviteLinkChanges",
			@"videoChatChanges", @"forumChanges", @"subscriptionExtensions", nil];
	}
	return filters;
}

static NSDictionary *TGEventsCategory(NSString *title, NSArray *filters) {
	return [NSDictionary dictionaryWithObjectsAndKeys:
			title, @"title", filters, @"filters", nil];
}

static NSArray *TGEventsMainCategories(void) {
	static NSArray *categories = nil;
	if (!categories) {
		categories = [NSArray arrayWithObjects:
				TGEventsCategory(TGStr_Channel_AdminLogFilter_EventsRestrictions(),
								  @[ @"memberRestrictions" ]),
			TGEventsCategory(TGStr_Channel_AdminLogFilter_EventsAdmins(),
							  @[ @"memberPromotions" ]),
			TGEventsCategory(TGStr_Channel_AdminLogFilter_EventsNewMembers(),
							  @[ @"memberJoins", @"memberInvites" ]),
			TGEventsCategory(TGStr_Channel_AdminLogFilter_EventsLeaving(),
							  @[ @"memberLeaves" ]),
			TGEventsCategory(TGStr_Channel_AdminLogFilter_EventsInfo(),
							  @[ @"infoChanges", @"settingChanges" ]),
			TGEventsCategory(TGStr_Channel_AdminLogFilter_EventsDeletedMessages(),
							  @[ @"messageDeletions" ]),
			TGEventsCategory(TGStr_Channel_AdminLogFilter_EventsEditedMessages(),
							  @[ @"messageEdits" ]),
			TGEventsCategory(TGStr_Channel_AdminLogFilter_EventsPinned(),
							  @[ @"messagePins" ]),
			nil];
	}
	return categories;
}

static NSArray *TGEventsOtherCategories(void) {
	static NSArray *categories = nil;
	if (!categories) {
		categories = [NSArray arrayWithObjects:
				TGEventsCategory(TGStr_Channel_AdminLogFilter_EventsInviteLinks(),
								  @[ @"inviteLinkChanges" ]),
			TGEventsCategory(TGStr_Channel_AdminLogFilter_EventsCalls(),
							  @[ @"videoChatChanges" ]),
			TGEventsCategory(TGStr_ChatEvents_CategoryTopics(),
							  @[ @"forumChanges" ]),
			TGEventsCategory(TGStr_ChatEvents_CategoryMemberTags(),
							  @[ @"memberTagChanges" ]),
			TGEventsCategory(TGStr_ChatEvents_CategorySubscriptions(),
							  @[ @"subscriptionExtensions" ]),
			nil];
	}
	return categories;
}

@interface TGChatEventsFilterController () <TGChatEventsFilterScreenSource, TGChatEventsOtherScreenSource>

@property (nonatomic, strong) NSMutableArray *selection;
@property (nonatomic, strong) NSArray *administrators;
@property (nonatomic, strong) NSMutableArray *userSelection;
@property (nonatomic, assign) BOOL otherActions;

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
		for (NSDictionary *admin in _administrators) {
			NSNumber *userId = TGEventsNumber(admin, @"userId");
			if (userId)
				[_userSelection addObject:userId];
		}
	}
	return self;
}

- (instancetype)initWithSelection:(NSMutableArray *)selection {
	__block __weak TGChatEventsFilterController *source = nil;
	self = [super initWithBuilder:^{ return TGChatEventsOtherScreenBuild(source); } style:TGChatEventsOtherScreenStyle()];
	if (!self)
		return nil;
	source = self;
	_selection = selection;
	_administrators = [NSArray array];
	_userSelection = [NSMutableArray array];
	_otherActions = YES;
	return self;
}

- (NSArray *)categories {
	return self.otherActions ? TGEventsOtherCategories() : TGEventsMainCategories();
}

- (BOOL)isCategorySelected:(NSDictionary *)category {
	NSArray *filters = category[@"filters"];
	for (NSString *filter in filters) {
		if (![self.selection containsObject:filter])
			return NO;
	}
	return filters.count != 0;
}

- (void)setCategory:(NSDictionary *)category selected:(BOOL)selected {
	for (NSString *filter in category[@"filters"]) {
		if (selected) {
			if (![self.selection containsObject:filter])
				[self.selection addObject:filter];
		} else {
			[self.selection removeObject:filter];
		}
	}
}

- (NSInteger)selectedOtherCount {
	NSInteger count = 0;
	for (NSDictionary *category in TGEventsOtherCategories()) {
		if ([self isCategorySelected:category])
			count++;
	}
	return count;
}

- (BOOL)allActionsSelected {
	return self.selection.count == TGEventsAllFilters().count;
}

- (NSDictionary *)adminAtIndex:(NSInteger)index {
	if (index < 0 || index >= (NSInteger)self.administrators.count)
		return nil;
	NSDictionary *admin = self.administrators[index];
	return [admin isKindOfClass:[NSDictionary class]] ? admin : nil;
}

- (NSString *)adminNameAtIndex:(NSInteger)index {
	NSString *name = TGEventsText([self adminAtIndex:index], @"name");
	return name.length ? name : TGStr_ChatEvents_UnknownAdminName();
}

- (NSString *)adminStatusAtIndex:(NSInteger)index {
	NSDictionary *admin = [self adminAtIndex:index];
	if (!admin)
		return TGStr_GroupInfo_LabelAdmin();
	NSString *custom = TGEventsText(admin, @"customTitle");
	if (custom.length)
		return custom;
	return [TGEventsNumber(admin, @"isOwner") boolValue]
		? TGStr_GroupInfo_LabelOwner()
		: TGStr_GroupInfo_LabelAdmin();
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	if (!self.otherActions)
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
	if (!self.otherActions) {
		TGTableRow *other = [TGTableRow disclosureRowWithIdentifier:@"otherActions"
															  title:TGStr_ChatEvents_OtherActions()
															 detail:[NSString stringWithFormat:@"%d / %d",
																		(int)[self selectedOtherCount], (int)TGEventsOtherCategories().count]
															 action:^{ [weakSelf openOtherActions]; }];
		[rows addObject:other];
	}
	return rows;
}

- (void)toggleCategory:(NSDictionary *)category {
	[self setCategory:category selected:![self isCategorySelected:category]];
	[self refreshScreen];
}

- (void)openOtherActions {
	TGChatEventsFilterController *controller = [[TGChatEventsFilterController alloc] initWithSelection:self.selection];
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
		NSNumber *userId = TGEventsNumber([self adminAtIndex:index], @"userId");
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
		for (NSDictionary *admin in self.administrators) {
			NSNumber *userId = TGEventsNumber(admin, @"userId");
			if (userId)
				[self.userSelection addObject:userId];
		}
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
