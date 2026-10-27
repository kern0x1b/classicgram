#import "TGPrivacyViewController.h"
#import "TGPrivacyViewControllerInternal.h"
#import "TGPrivacyRuleScreen.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Privacy.h"
#import "TGFlattenPrivacy.h"
#import "TGTheme.h"
#import "TGTableRow.h"

#import "TGPrivacyContactPickerViewController.h"
#import "TGPrivacyBotsFlags.h"

@interface TGPrivacyRuleViewController () <TGPrivacyRuleScreenSource>
@property (nonatomic, strong) NSString *setting;
@property (nonatomic, strong) NSString *value;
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
	__block __weak TGPrivacyRuleViewController *source = nil;
	self = [super initWithBuilder:^{ return TGPrivacyRuleScreenBuild(source); } style:TGPrivacyRuleScreenStyle()];
	if (self) {
		source = self;
		_setting = setting;
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] privacyRuleDetailed:self.setting completion:^(NSDictionary *info) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (![info isKindOfClass:[NSDictionary class]]) {
			TGPrivacyComplain(TGStr_Privacy_TheSettingCouldNotBeRead());
			[strongSelf refreshScreen];
			return;
		}
		strongSelf.loaded = YES;
		{
			id value = info[@"value"];
			strongSelf.value = [value isKindOfClass:[NSString class]] ? value : @"everybody";
			id allowed = info[@"allowedUserIds"];
			id restricted = info[@"restrictedUserIds"];
			strongSelf.allowedUsers = [allowed isKindOfClass:[NSArray class]] ? allowed : nil;
			strongSelf.restrictedUsers =
				[restricted isKindOfClass:[NSArray class]] ? restricted : nil;
			id allowedChats = info[@"allowedChatIds"];
			id restrictedChats = info[@"restrictedChatIds"];
			strongSelf.allowedChats =
				[allowedChats isKindOfClass:[NSArray class]] ? allowedChats : nil;
			strongSelf.restrictedChats =
				[restrictedChats isKindOfClass:[NSArray class]] ? restrictedChats : nil;
			strongSelf.allowBots = [info[@"allowBots"] boolValue];
			strongSelf.restrictBots = [info[@"restrictBots"] boolValue];
			strongSelf.allowPremiumUsers = [info[@"allowPremiumUsers"] boolValue];
		}
		[strongSelf refreshScreen];
	}];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
}

- (NSString *)screenTitle {
	return [TGClient titleForPrivacySetting:self.setting];
}

- (NSArray *)values {
	if ([self.setting isEqualToString:@"AllowFindingByPhoneNumber"])
		return [NSArray arrayWithObjects:@"everybody", @"contacts", nil];
	return [NSArray arrayWithObjects:@"everybody", @"contacts", @"nobody", nil];
}

- (NSString *)titleForValue:(NSString *)value {
	if ([value isEqualToString:@"contacts"])
		return TGStr_PrivacySettings_LastSeenContacts();
	if ([value isEqualToString:@"nobody"])
		return TGStr_PrivacySettings_LastSeenNobody();
	return TGStr_PrivacySettings_LastSeenEverybody();
}

- (BOOL)showsAllowedRow {
	if (!TGPrivacySettingSupportsExceptions(self.setting))
		return NO;
	return ![self.value isEqualToString:@"everybody"];
}

- (BOOL)showsRestrictedRow {
	if (!TGPrivacySettingSupportsExceptions(self.setting))
		return NO;
	return ![self.value isEqualToString:@"nobody"];
}

- (BOOL)showsBotsRow {
	return self.loaded && [self.setting isEqualToString:@"AutosaveGifts"];
}

- (BOOL)showsPremiumRow {
	return self.loaded && [self.setting isEqualToString:@"AllowChatInvites"] && ![self.value isEqualToString:@"everybody"];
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

- (NSArray *)valueRows {
	NSMutableArray *rows = [NSMutableArray array];
	if (!self.loaded)
		return rows;
	__weak typeof(self) weakSelf = self;
	for (NSString *value in [self values]) {
		TGTableRow *row = [TGTableRow valueRowWithIdentifier:[@"value_" stringByAppendingString:value]
													   title:[self titleForValue:value]
													  detail:nil
													copyable:NO];
		row.titleStyle = TGTableTextStyleBold17;
		row = [[row checkedWhen:[value isEqualToString:self.value]] tappedWith:^{
			[weakSelf chooseValue:value];
		}];
		[rows addObject:row];
	}
	return rows;
}

- (NSArray *)exceptionRows {
	NSMutableArray *rows = [NSMutableArray array];
	if (!self.loaded)
		return rows;
	__weak typeof(self) weakSelf = self;
	if ([self showsAllowedRow])
		[rows addObject:[self exceptionRowAllowed:YES]];
	if ([self showsRestrictedRow])
		[rows addObject:[self exceptionRowAllowed:NO]];
	if ([self showsBotsRow]) {
		BOOL everybody = [self.value isEqualToString:@"everybody"];
		[rows addObject:[TGTableRow switchRowWithIdentifier:@"bots"
													  title:everybody ? TGStr_Privacy_ExcludeBots() : TGStr_Privacy_IncludeBots()
														 on:everybody ? self.restrictBots : self.allowBots
													changed:^(BOOL on) {
														[weakSelf toggleBotsOn:on];
													}]];
	}
	if ([self showsPremiumRow]) {
		[rows addObject:[TGTableRow switchRowWithIdentifier:@"premium"
													  title:TGStr_Privacy_IncludePremiumUsers()
														 on:self.allowPremiumUsers
													changed:^(BOOL on) {
														[weakSelf togglePremiumOn:on];
													}]];
	}
	return rows;
}

- (TGTableRow *)exceptionRowAllowed:(BOOL)allowed {
	NSArray *list = allowed ? self.allowedUsers : self.restrictedUsers;
	NSString *detail = list.count ? TGStr_UserCount((NSInteger)list.count) : TGStr_PrivacyLastSeenSettings_EmpryUsersPlaceholder();
	NSString *title = allowed ? TGStr_PrivacyLastSeenSettings_AlwaysShareWith() : TGStr_PrivacyLastSeenSettings_NeverShareWith();
	__weak typeof(self) weakSelf = self;
	TGTableRow *row = [TGTableRow disclosureRowWithIdentifier:allowed ? @"allowed" : @"restricted"
														title:title
													   detail:detail
													   action:^{
														   [weakSelf editExceptionsAllowed:allowed];
													   }];
	row.titleStyle = TGTableTextStyleBold17;
	return row;
}

- (void)saveExceptionsAllowed:(NSArray *)allowed restricted:(NSArray *)restricted {
	NSArray *previousAllowed = self.allowedUsers;
	NSArray *previousRestricted = self.restrictedUsers;
	self.allowedUsers = allowed;
	self.restrictedUsers = restricted;
	[self refreshScreen];

	BOOL effectiveAllowBots = NO;
	BOOL effectiveRestrictBots = NO;
	TGPrivacyEffectiveBotsFlags(self.value, self.allowBots, self.restrictBots,
		&effectiveAllowBots, &effectiveRestrictBots);

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] setPrivacyRule:self.setting
								   to:self.value
						 allowedUsers:allowed
					  restrictedUsers:restricted
						 allowedChats:self.allowedChats
					  restrictedChats:self.restrictedChats
							allowBots:effectiveAllowBots
						 restrictBots:effectiveRestrictBots
					allowPremiumUsers:self.allowPremiumUsers
						   completion:^(BOOL ok) {
							   __strong typeof(weakSelf) strongSelf = weakSelf;
							   if (ok || !strongSelf)
								   return;
							   strongSelf.allowedUsers = previousAllowed;
							   strongSelf.restrictedUsers = previousRestricted;
							   [strongSelf refreshScreen];
							   TGPrivacyComplain(TGStr_Privacy_TheExceptionsCouldNotBeSaved());
						   }];
}

- (void)toggleBotsOn:(BOOL)on {
	BOOL previousBots = self.allowBots;
	BOOL previousRestrictBots = self.restrictBots;
	BOOL previousPremium = self.allowPremiumUsers;

	if ([self.value isEqualToString:@"everybody"])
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
	[[TGClient shared] setPrivacyRule:self.setting
								   to:self.value
						 allowedUsers:self.allowedUsers
					  restrictedUsers:self.restrictedUsers
						 allowedChats:self.allowedChats
					  restrictedChats:self.restrictedChats
							allowBots:effectiveAllowBots
						 restrictBots:effectiveRestrictBots
					allowPremiumUsers:self.allowPremiumUsers
						   completion:^(BOOL ok) {
							   __strong typeof(weakSelf) strongSelf = weakSelf;
							   if (ok || !strongSelf)
								   return;
							   strongSelf.allowBots = previousBots;
							   strongSelf.restrictBots = previousRestrictBots;
							   strongSelf.allowPremiumUsers = previousPremium;
							   [strongSelf refreshScreen];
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
					   NSArray *restricted = TGPrivacyExceptionListRemoving(strongSelf.restrictedUsers, userIds);
					   [strongSelf saveExceptionsAllowed:userIds restricted:restricted];
				   } else {
					   NSArray *stillAllowed = TGPrivacyExceptionListRemoving(strongSelf.allowedUsers, userIds);
					   [strongSelf saveExceptionsAllowed:stillAllowed restricted:userIds];
				   }
			   }];
	[self.navigationController pushViewController:picker animated:YES];
}

- (void)chooseValue:(NSString *)picked {
	if (!self.loaded || [picked isEqualToString:self.value])
		return;

	NSString *previous = self.value;
	self.value = picked;
	[self refreshScreen];

	BOOL effectiveAllowBots = NO;
	BOOL effectiveRestrictBots = NO;
	TGPrivacyEffectiveBotsFlags(picked, self.allowBots, self.restrictBots,
		&effectiveAllowBots, &effectiveRestrictBots);
	self.allowBots = effectiveAllowBots;
	self.restrictBots = effectiveRestrictBots;

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] setPrivacyRule:self.setting
								   to:picked
						 allowedUsers:self.allowedUsers
					  restrictedUsers:self.restrictedUsers
						 allowedChats:self.allowedChats
					  restrictedChats:self.restrictedChats
							allowBots:effectiveAllowBots
						 restrictBots:effectiveRestrictBots
					allowPremiumUsers:self.allowPremiumUsers
						   completion:^(BOOL ok) {
							   __strong typeof(weakSelf) strongSelf = weakSelf;
							   if (ok || !strongSelf)
								   return;
							   strongSelf.value = previous;
							   [strongSelf refreshScreen];
							   TGPrivacyComplain(TGStr_Privacy_TheSettingCouldNotBeChanged());
						   }];
}

@end
