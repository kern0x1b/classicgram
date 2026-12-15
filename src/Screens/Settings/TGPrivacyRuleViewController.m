#import "TGPrivacyViewController.h"
#import "TGPrivacySettings.h"
#import "TGPrivacyViewControllerInternal.h"
#import "TGPrivacyRuleListBridge.h"
#import "TGPrivacyRuleModels.h"
#import "TGPrivacyRuleRowModel.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Privacy.h"
#import "TGPrivacyService.h"
#import "TDError.h"
#import "TGPrivacyRule.h"
#import "TGTheme.h"

#import "TGPrivacyContactPickerViewController.h"
#import "TGPrivacyBotsFlags.h"

@interface TGPrivacyRuleViewController () <TGPrivacyRuleListHandler>
@property (nonatomic, strong) TGPrivacyRuleListBridge *list;
@property (nonatomic, strong) NSString *setting;
@property (nonatomic, assign) TGPrivacyBaseValue value;
@property (nonatomic, strong) NSArray *allowedUsers;
@property (nonatomic, strong) NSArray *restrictedUsers;
@property (nonatomic, strong) NSArray *allowedChats;
@property (nonatomic, strong) NSArray *restrictedChats;
@property (nonatomic, assign) BOOL allowBots;
@property (nonatomic, assign) BOOL restrictBots;
@property (nonatomic, assign) BOOL allowPremiumUsers;
@property (nonatomic, assign) BOOL loaded;
@end

@implementation TGPrivacyRuleViewController

- (instancetype)initWithSetting:(NSString *)setting {
	TGPrivacyRuleListBridge *list = [[TGPrivacyRuleListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
		_setting = setting;
	}
	return self;
}

- (void)loadModelsWithCompletion:(void (^)(TGPrivacyRuleModels *container, NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[TGPrivacyService privacyRuleDetailed:self.setting completion:^(TGPrivacyRule *rule, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error || rule.value == TGPrivacyBaseValueUnknown) {
			TGPrivacyComplain(TGStr_Privacy_TheSettingCouldNotBeRead());
			TGPrivacyRuleModels *container = [[TGPrivacyRuleModels alloc] init];
			container.values = @[];
			container.exceptions = @[];
			completion(container, nil);
			return;
		}
		strongSelf.loaded = YES;
		strongSelf.value = rule.value;
		strongSelf.allowedUsers = rule.allowedUserIds;
		strongSelf.restrictedUsers = rule.restrictedUserIds;
		strongSelf.allowedChats = rule.allowedChatIds;
		strongSelf.restrictedChats = rule.restrictedChatIds;
		strongSelf.allowBots = rule.allowBots;
		strongSelf.restrictBots = rule.restrictBots;
		strongSelf.allowPremiumUsers = rule.allowPremiumUsers;
		TGPrivacyRuleModels *container = [[TGPrivacyRuleModels alloc] init];
		container.values = [strongSelf builtValueModels];
		container.exceptions = [strongSelf builtExceptionModels];
		completion(container, nil);
	}];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
}

- (NSString *)screenTitle {
	return [TGPrivacySettings titleForPrivacySetting:self.setting];
}

- (NSArray *)values {
	if ([self.setting isEqualToString:@"AllowFindingByPhoneNumber"])
		return @[@(TGPrivacyBaseValueEverybody), @(TGPrivacyBaseValueContacts)];
	return @[@(TGPrivacyBaseValueEverybody), @(TGPrivacyBaseValueContacts), @(TGPrivacyBaseValueNobody)];
}

- (NSString *)titleForValue:(TGPrivacyBaseValue)value {
	switch (value) {
		case TGPrivacyBaseValueContacts:
			return TGStr_PrivacySettings_LastSeenContacts();
		case TGPrivacyBaseValueNobody:
			return TGStr_PrivacySettings_LastSeenNobody();
		case TGPrivacyBaseValueEverybody:
		case TGPrivacyBaseValueUnknown:
			return TGStr_PrivacySettings_LastSeenEverybody();
	}
}

- (BOOL)showsAllowedRow {
	if (![TGPrivacyRule settingSupportsExceptions:self.setting])
		return NO;
	return self.value != TGPrivacyBaseValueEverybody;
}

- (BOOL)showsRestrictedRow {
	if (![TGPrivacyRule settingSupportsExceptions:self.setting])
		return NO;
	return self.value != TGPrivacyBaseValueNobody;
}

- (BOOL)showsBotsRow {
	return self.loaded && [self.setting isEqualToString:@"AutosaveGifts"];
}

- (BOOL)showsPremiumRow {
	return self.loaded && [self.setting isEqualToString:@"AllowChatInvites"] && self.value != TGPrivacyBaseValueEverybody;
}

- (BOOL)showsExceptions {
	return self.loaded;
}

- (NSString *)valueFooter {
	if (!self.loaded)
		return TGStr_Channel_NotificationLoading();
	if ([self.setting isEqualToString:@"AllowFindingByPhoneNumber"])
		return TGStr_Privacy_FindByPhoneNumberRestriction();
	if ([self.setting isEqualToString:@"ShowPhoneNumber"])
		return TGStr_PrivacyPhoneNumberSettings_CustomHelp();
	return nil;
}

- (NSArray *)builtValueModels {
	NSMutableArray *models = [NSMutableArray array];
	if (!self.loaded)
		return models;
	for (NSNumber *boxed in [self values]) {
		TGPrivacyBaseValue value = (TGPrivacyBaseValue)boxed.integerValue;
		TGPrivacyRuleRowModel *model = [[TGPrivacyRuleRowModel alloc] init];
		model.identifier = [@"value_" stringByAppendingString:TGPrivacyBaseValueName(value)];
		model.title = [self titleForValue:value];
		model.isCheck = YES;
		model.selected = value == self.value;
		model.key = TGPrivacyBaseValueName(value);
		[models addObject:model];
	}
	return models;
}

- (NSArray *)builtExceptionModels {
	NSMutableArray *models = [NSMutableArray array];
	if (!self.loaded)
		return models;
	if ([self showsAllowedRow]) {
		TGPrivacyRuleRowModel *model = [[TGPrivacyRuleRowModel alloc] init];
		model.identifier = @"allowed";
		model.title = TGStr_PrivacyLastSeenSettings_AlwaysShareWith();
		model.detail = self.allowedUsers.count ? TGStr_UserCount((NSInteger)self.allowedUsers.count) : TGStr_PrivacyLastSeenSettings_EmpryUsersPlaceholder();
		model.isDisclosure = YES;
		model.kind = TGPrivacyExceptionKindAllowed;
		[models addObject:model];
	}
	if ([self showsRestrictedRow]) {
		TGPrivacyRuleRowModel *model = [[TGPrivacyRuleRowModel alloc] init];
		model.identifier = @"restricted";
		model.title = TGStr_PrivacyLastSeenSettings_NeverShareWith();
		model.detail = self.restrictedUsers.count ? TGStr_UserCount((NSInteger)self.restrictedUsers.count) : TGStr_PrivacyLastSeenSettings_EmpryUsersPlaceholder();
		model.isDisclosure = YES;
		model.kind = TGPrivacyExceptionKindRestricted;
		[models addObject:model];
	}
	if ([self showsBotsRow]) {
		BOOL everybody = self.value == TGPrivacyBaseValueEverybody;
		TGPrivacyRuleRowModel *model = [[TGPrivacyRuleRowModel alloc] init];
		model.identifier = @"bots";
		model.title = everybody ? TGStr_Privacy_ExcludeBots() : TGStr_Privacy_IncludeBots();
		model.value = everybody ? self.restrictBots : self.allowBots;
		model.isSwitch = YES;
		model.kind = TGPrivacyExceptionKindBots;
		[models addObject:model];
	}
	if ([self showsPremiumRow]) {
		TGPrivacyRuleRowModel *model = [[TGPrivacyRuleRowModel alloc] init];
		model.identifier = @"premium";
		model.title = TGStr_Privacy_IncludePremiumUsers();
		model.value = self.allowPremiumUsers;
		model.isSwitch = YES;
		model.kind = TGPrivacyExceptionKindPremium;
		[models addObject:model];
	}
	return models;
}

- (void)refreshModels {
	self.list.valuesModels = [self builtValueModels];
	self.list.exceptionsModels = [self builtExceptionModels];
	[self refreshScreen];
}

- (void)selectValuesModel:(TGPrivacyRuleRowModel *)model {
	[self chooseValue:TGPrivacyBaseValueNamed(model.key)];
}

- (BOOL)isSelectedValuesModel:(TGPrivacyRuleRowModel *)model {
	return model.selected;
}

- (void)setValuesModel:(TGPrivacyRuleRowModel *)model on:(BOOL)on {
	(void)model;
	(void)on;
}

- (void)selectExceptionsModel:(TGPrivacyRuleRowModel *)model {
	switch (model.kind) {
		case TGPrivacyExceptionKindAllowed:
			[self editExceptionsAllowed:YES];
			break;
		case TGPrivacyExceptionKindRestricted:
			[self editExceptionsAllowed:NO];
			break;
		case TGPrivacyExceptionKindNone:
		case TGPrivacyExceptionKindBots:
		case TGPrivacyExceptionKindPremium:
			break;
	}
}

- (BOOL)isSelectedExceptionsModel:(TGPrivacyRuleRowModel *)model {
	(void)model;
	return NO;
}

- (void)setExceptionsModel:(TGPrivacyRuleRowModel *)model on:(BOOL)on {
	switch (model.kind) {
		case TGPrivacyExceptionKindBots:
			[self toggleBotsOn:on];
			break;
		case TGPrivacyExceptionKindPremium:
			[self togglePremiumOn:on];
			break;
		case TGPrivacyExceptionKindNone:
		case TGPrivacyExceptionKindAllowed:
		case TGPrivacyExceptionKindRestricted:
			break;
	}
}

- (void)saveExceptionsAllowed:(NSArray *)allowed restricted:(NSArray *)restricted {
	NSArray *previousAllowed = self.allowedUsers;
	NSArray *previousRestricted = self.restrictedUsers;
	self.allowedUsers = allowed;
	self.restrictedUsers = restricted;
	[self refreshModels];

	BOOL effectiveAllowBots = NO;
	BOOL effectiveRestrictBots = NO;
	TGPrivacyEffectiveBotsFlags(self.value, self.allowBots, self.restrictBots,
		&effectiveAllowBots, &effectiveRestrictBots);

	__weak typeof(self) weakSelf = self;
	[TGPrivacyService setPrivacyRule:self.setting
								   to:self.value
						 allowedUsers:allowed
					  restrictedUsers:restricted
						 allowedChats:self.allowedChats
					  restrictedChats:self.restrictedChats
							allowBots:effectiveAllowBots
						 restrictBots:effectiveRestrictBots
					allowPremiumUsers:self.allowPremiumUsers
						   completion:^(TDError *error) {
							   __strong typeof(weakSelf) strongSelf = weakSelf;
							   if (!error || !strongSelf)
								   return;
							   strongSelf.allowedUsers = previousAllowed;
							   strongSelf.restrictedUsers = previousRestricted;
							   [strongSelf refreshModels];
							   TGPrivacyComplain(TGStr_Privacy_TheExceptionsCouldNotBeSaved());
						   }];
}

- (void)toggleBotsOn:(BOOL)on {
	BOOL previousBots = self.allowBots;
	BOOL previousRestrictBots = self.restrictBots;
	BOOL previousPremium = self.allowPremiumUsers;

	if (self.value == TGPrivacyBaseValueEverybody)
		self.restrictBots = on;
	else
		self.allowBots = on;

	[self saveSwitchesRevertingBots:previousBots restrictBots:previousRestrictBots premium:previousPremium];
}

- (void)togglePremiumOn:(BOOL)on {
	BOOL previousBots = self.allowBots;
	BOOL previousRestrictBots = self.restrictBots;
	BOOL previousPremium = self.allowPremiumUsers;

	self.allowPremiumUsers = on;

	[self saveSwitchesRevertingBots:previousBots restrictBots:previousRestrictBots premium:previousPremium];
}

- (void)saveSwitchesRevertingBots:(BOOL)previousBots restrictBots:(BOOL)previousRestrictBots premium:(BOOL)previousPremium {
	BOOL effectiveAllowBots = NO;
	BOOL effectiveRestrictBots = NO;
	TGPrivacyEffectiveBotsFlags(self.value, self.allowBots, self.restrictBots,
		&effectiveAllowBots, &effectiveRestrictBots);

	__weak typeof(self) weakSelf = self;
	[TGPrivacyService setPrivacyRule:self.setting
								   to:self.value
						 allowedUsers:self.allowedUsers
					  restrictedUsers:self.restrictedUsers
						 allowedChats:self.allowedChats
					  restrictedChats:self.restrictedChats
							allowBots:effectiveAllowBots
						 restrictBots:effectiveRestrictBots
					allowPremiumUsers:self.allowPremiumUsers
						   completion:^(TDError *error) {
							   __strong typeof(weakSelf) strongSelf = weakSelf;
							   if (!error || !strongSelf)
								   return;
							   strongSelf.allowBots = previousBots;
							   strongSelf.restrictBots = previousRestrictBots;
							   strongSelf.allowPremiumUsers = previousPremium;
							   [strongSelf refreshModels];
							   TGPrivacyComplain(TGStr_Privacy_TheSettingCouldNotBeChanged());
						   }];
}

- (void)editExceptionsAllowed:(BOOL)allowed {
	__weak typeof(self) weakSelf = self;
	NSArray *current = allowed ? self.allowedUsers : self.restrictedUsers;
	NSString *title = allowed
		? TGStr_PrivacyLastSeenSettings_AlwaysShareWith()
		: TGStr_PrivacyLastSeenSettings_NeverShareWith();
	TGPrivacyContactPickerViewController *picker =
		[[TGPrivacyContactPickerViewController alloc]
			initWithTitle:title
				 selected:current
			   completion:^(NSArray *userIds) {
				   __strong typeof(weakSelf) strongSelf = weakSelf;
				   if (!strongSelf)
					   return;
				   if (allowed) {
					   NSArray *restricted = [TGPrivacyRule idsRemoving:userIds from:strongSelf.restrictedUsers];
					   [strongSelf saveExceptionsAllowed:userIds restricted:restricted];
				   } else {
					   NSArray *stillAllowed = [TGPrivacyRule idsRemoving:userIds from:strongSelf.allowedUsers];
					   [strongSelf saveExceptionsAllowed:stillAllowed restricted:userIds];
				   }
			   }];
	[self.navigationController pushViewController:picker animated:YES];
}

- (void)chooseValue:(TGPrivacyBaseValue)picked {
	if (!self.loaded || picked == self.value)
		return;

	TGPrivacyBaseValue previous = self.value;
	self.value = picked;
	[self refreshModels];

	BOOL effectiveAllowBots = NO;
	BOOL effectiveRestrictBots = NO;
	TGPrivacyEffectiveBotsFlags(picked, self.allowBots, self.restrictBots,
		&effectiveAllowBots, &effectiveRestrictBots);
	self.allowBots = effectiveAllowBots;
	self.restrictBots = effectiveRestrictBots;

	__weak typeof(self) weakSelf = self;
	[TGPrivacyService setPrivacyRule:self.setting
								   to:picked
						 allowedUsers:self.allowedUsers
					  restrictedUsers:self.restrictedUsers
						 allowedChats:self.allowedChats
					  restrictedChats:self.restrictedChats
							allowBots:effectiveAllowBots
						 restrictBots:effectiveRestrictBots
					allowPremiumUsers:self.allowPremiumUsers
						   completion:^(TDError *error) {
							   __strong typeof(weakSelf) strongSelf = weakSelf;
							   if (!error || !strongSelf)
								   return;
							   strongSelf.value = previous;
							   [strongSelf refreshModels];
							   TGPrivacyComplain(TGStr_Privacy_TheSettingCouldNotBeChanged());
						   }];
}

@end
