#import "TGPrivacyRule.h"
#import "TDLib.h"

static NSArray<NSNumber *> *TGPrivacyExceptionKinds(void) {
	return @[
		@(TDUserPrivacySettingRuleKindUserPrivacySettingRuleRestrictUsers),
		@(TDUserPrivacySettingRuleKindUserPrivacySettingRuleRestrictChatMembers),
		@(TDUserPrivacySettingRuleKindUserPrivacySettingRuleRestrictBots),
		@(TDUserPrivacySettingRuleKindUserPrivacySettingRuleAllowUsers),
		@(TDUserPrivacySettingRuleKindUserPrivacySettingRuleAllowChatMembers),
		@(TDUserPrivacySettingRuleKindUserPrivacySettingRuleAllowBots),
		@(TDUserPrivacySettingRuleKindUserPrivacySettingRuleAllowPremiumUsers),
	];
}

static BOOL TGPrivacyRuleKindIsBase(TDUserPrivacySettingRuleKind kind) {
	switch (kind) {
		case TDUserPrivacySettingRuleKindUserPrivacySettingRuleAllowAll:
		case TDUserPrivacySettingRuleKindUserPrivacySettingRuleAllowContacts:
		case TDUserPrivacySettingRuleKindUserPrivacySettingRuleRestrictAll:
		case TDUserPrivacySettingRuleKindUserPrivacySettingRuleRestrictContacts:
			return YES;
		case TDUserPrivacySettingRuleKindUserPrivacySettingRuleAllowBots:
		case TDUserPrivacySettingRuleKindUserPrivacySettingRuleAllowPremiumUsers:
		case TDUserPrivacySettingRuleKindUserPrivacySettingRuleAllowUsers:
		case TDUserPrivacySettingRuleKindUserPrivacySettingRuleAllowChatMembers:
		case TDUserPrivacySettingRuleKindUserPrivacySettingRuleRestrictBots:
		case TDUserPrivacySettingRuleKindUserPrivacySettingRuleRestrictUsers:
		case TDUserPrivacySettingRuleKindUserPrivacySettingRuleRestrictChatMembers:
		case TDUserPrivacySettingRuleKindUnknown:
			return NO;
	}
}

NSString *TGPrivacyBaseValueName(TGPrivacyBaseValue value) {
	switch (value) {
		case TGPrivacyBaseValueEverybody:
			return @"everybody";
		case TGPrivacyBaseValueContacts:
			return @"contacts";
		case TGPrivacyBaseValueNobody:
			return @"nobody";
		case TGPrivacyBaseValueUnknown:
			return nil;
	}
}

TGPrivacyBaseValue TGPrivacyBaseValueNamed(NSString *name) {
	for (NSInteger raw = TGPrivacyBaseValueEverybody; raw <= TGPrivacyBaseValueNobody; raw++) {
		if ([TGPrivacyBaseValueName((TGPrivacyBaseValue)raw) isEqualToString:name])
			return (TGPrivacyBaseValue)raw;
	}
	return TGPrivacyBaseValueUnknown;
}

static TDUserPrivacySettingRule *TGPrivacyBaseRule(TGPrivacyBaseValue value) {
	switch (value) {
		case TGPrivacyBaseValueEverybody:
			return [[TDUserPrivacySettingRuleAllowAll alloc] init];
		case TGPrivacyBaseValueContacts:
			return [[TDUserPrivacySettingRuleAllowContacts alloc] init];
		case TGPrivacyBaseValueNobody:
			return [[TDUserPrivacySettingRuleRestrictAll alloc] init];
		case TGPrivacyBaseValueUnknown:
			return nil;
	}
}

static TDUserPrivacySettingRule *TGPrivacyExceptionRule(TDUserPrivacySettingRuleKind kind, TGPrivacyRule *rule) {
	switch (kind) {
		case TDUserPrivacySettingRuleKindUserPrivacySettingRuleRestrictUsers:
			if (rule.restrictedUserIds.count == 0)
				return nil;
			return [[TDUserPrivacySettingRuleRestrictUsers alloc] initWithUserIds:rule.restrictedUserIds];
		case TDUserPrivacySettingRuleKindUserPrivacySettingRuleRestrictChatMembers:
			if (rule.restrictedChatIds.count == 0)
				return nil;
			return [[TDUserPrivacySettingRuleRestrictChatMembers alloc] initWithChatIds:rule.restrictedChatIds];
		case TDUserPrivacySettingRuleKindUserPrivacySettingRuleRestrictBots:
			if (!rule.restrictBots)
				return nil;
			return [[TDUserPrivacySettingRuleRestrictBots alloc] init];
		case TDUserPrivacySettingRuleKindUserPrivacySettingRuleAllowUsers:
			if (rule.allowedUserIds.count == 0)
				return nil;
			return [[TDUserPrivacySettingRuleAllowUsers alloc] initWithUserIds:rule.allowedUserIds];
		case TDUserPrivacySettingRuleKindUserPrivacySettingRuleAllowChatMembers:
			if (rule.allowedChatIds.count == 0)
				return nil;
			return [[TDUserPrivacySettingRuleAllowChatMembers alloc] initWithChatIds:rule.allowedChatIds];
		case TDUserPrivacySettingRuleKindUserPrivacySettingRuleAllowBots:
			if (!rule.allowBots)
				return nil;
			return [[TDUserPrivacySettingRuleAllowBots alloc] init];
		case TDUserPrivacySettingRuleKindUserPrivacySettingRuleAllowPremiumUsers:
			if (!rule.allowPremiumUsers)
				return nil;
			return [[TDUserPrivacySettingRuleAllowPremiumUsers alloc] init];
		case TDUserPrivacySettingRuleKindUserPrivacySettingRuleAllowAll:
		case TDUserPrivacySettingRuleKindUserPrivacySettingRuleAllowContacts:
		case TDUserPrivacySettingRuleKindUserPrivacySettingRuleRestrictAll:
		case TDUserPrivacySettingRuleKindUserPrivacySettingRuleRestrictContacts:
		case TDUserPrivacySettingRuleKindUnknown:
			return nil;
	}
}

@implementation TGPrivacyRule

- (instancetype)initWithValue:(TGPrivacyBaseValue)value
			   allowedUserIds:(NSArray<NSNumber *> *)allowedUserIds
			restrictedUserIds:(NSArray<NSNumber *> *)restrictedUserIds
			   allowedChatIds:(NSArray<NSNumber *> *)allowedChatIds
			restrictedChatIds:(NSArray<NSNumber *> *)restrictedChatIds
					allowBots:(BOOL)allowBots
				 restrictBots:(BOOL)restrictBots
			allowPremiumUsers:(BOOL)allowPremiumUsers {
	self = [super init];
	if (self) {
		_value = value;
		_allowedUserIds = [allowedUserIds copy];
		_restrictedUserIds = [restrictedUserIds copy];
		_allowedChatIds = [allowedChatIds copy];
		_restrictedChatIds = [restrictedChatIds copy];
		_allowBots = allowBots;
		_restrictBots = restrictBots;
		_allowPremiumUsers = allowPremiumUsers;
	}
	return self;
}

+ (instancetype)ruleFromRules:(TDUserPrivacySettingRules *)rules {
	TGPrivacyBaseValue value = TGPrivacyBaseValueUnknown;
	NSMutableArray<NSNumber *> *allowedUserIds = [NSMutableArray array];
	NSMutableArray<NSNumber *> *restrictedUserIds = [NSMutableArray array];
	NSMutableArray<NSNumber *> *allowedChatIds = [NSMutableArray array];
	NSMutableArray<NSNumber *> *restrictedChatIds = [NSMutableArray array];
	BOOL allowBots = NO;
	BOOL restrictBots = NO;
	BOOL allowPremiumUsers = NO;

	for (TDUserPrivacySettingRule *rule in rules.rules) {
		switch (rule.kind) {
			case TDUserPrivacySettingRuleKindUserPrivacySettingRuleAllowUsers:
				[allowedUserIds addObjectsFromArray:((TDUserPrivacySettingRuleAllowUsers *)rule).userIds];
				break;
			case TDUserPrivacySettingRuleKindUserPrivacySettingRuleRestrictUsers:
				[restrictedUserIds addObjectsFromArray:((TDUserPrivacySettingRuleRestrictUsers *)rule).userIds];
				break;
			case TDUserPrivacySettingRuleKindUserPrivacySettingRuleAllowChatMembers:
				[allowedChatIds addObjectsFromArray:((TDUserPrivacySettingRuleAllowChatMembers *)rule).chatIds];
				break;
			case TDUserPrivacySettingRuleKindUserPrivacySettingRuleRestrictChatMembers:
				[restrictedChatIds addObjectsFromArray:((TDUserPrivacySettingRuleRestrictChatMembers *)rule).chatIds];
				break;
			case TDUserPrivacySettingRuleKindUserPrivacySettingRuleAllowBots:
				allowBots = YES;
				break;
			case TDUserPrivacySettingRuleKindUserPrivacySettingRuleRestrictBots:
				restrictBots = YES;
				break;
			case TDUserPrivacySettingRuleKindUserPrivacySettingRuleAllowPremiumUsers:
				allowPremiumUsers = YES;
				break;
			case TDUserPrivacySettingRuleKindUserPrivacySettingRuleAllowAll:
				if (value == TGPrivacyBaseValueUnknown)
					value = TGPrivacyBaseValueEverybody;
				break;
			case TDUserPrivacySettingRuleKindUserPrivacySettingRuleAllowContacts:
				if (value == TGPrivacyBaseValueUnknown)
					value = TGPrivacyBaseValueContacts;
				break;
			case TDUserPrivacySettingRuleKindUserPrivacySettingRuleRestrictAll:
			case TDUserPrivacySettingRuleKindUserPrivacySettingRuleRestrictContacts:
				if (value == TGPrivacyBaseValueUnknown)
					value = TGPrivacyBaseValueNobody;
				break;
			case TDUserPrivacySettingRuleKindUnknown:
				break;
		}
	}

	return [[TGPrivacyRule alloc] initWithValue:value
								 allowedUserIds:allowedUserIds
							  restrictedUserIds:restrictedUserIds
								 allowedChatIds:allowedChatIds
							  restrictedChatIds:restrictedChatIds
									  allowBots:allowBots
								   restrictBots:restrictBots
							  allowPremiumUsers:allowPremiumUsers];
}

+ (TDUserPrivacySettingRules *)rulesApplying:(TGPrivacyRule *)rule
								   toCurrent:(TDUserPrivacySettingRules *)current {
	TDUserPrivacySettingRule *base = TGPrivacyBaseRule(rule.value);
	if (!base)
		return nil;

	NSArray<NSNumber *> *exceptionKinds = TGPrivacyExceptionKinds();
	NSMutableSet<NSNumber *> *placed = [NSMutableSet set];
	NSMutableArray<TDUserPrivacySettingRule *> *rules = [NSMutableArray array];

	for (TDUserPrivacySettingRule *existing in current.rules) {
		if (TGPrivacyRuleKindIsBase(existing.kind))
			continue;
		NSNumber *kind = @(existing.kind);
		if (![exceptionKinds containsObject:kind]) {
			[rules addObject:existing];
			continue;
		}
		if ([placed containsObject:kind])
			continue;
		[placed addObject:kind];
		TDUserPrivacySettingRule *rebuilt = TGPrivacyExceptionRule(existing.kind, rule);
		if (rebuilt)
			[rules addObject:rebuilt];
	}

	for (NSNumber *kind in exceptionKinds) {
		if ([placed containsObject:kind])
			continue;
		TDUserPrivacySettingRule *rebuilt = TGPrivacyExceptionRule((TDUserPrivacySettingRuleKind)kind.integerValue, rule);
		if (rebuilt)
			[rules addObject:rebuilt];
	}

	[rules addObject:base];
	return [[TDUserPrivacySettingRules alloc] initWithRules:rules];
}

+ (NSArray<NSNumber *> *)idsRemoving:(NSArray<NSNumber *> *)excluded
								from:(NSArray<NSNumber *> *)ids {
	NSSet<NSNumber *> *excludedSet = [NSSet setWithArray:excluded];
	NSMutableArray<NSNumber *> *kept = [NSMutableArray array];
	for (NSNumber *identifier in ids) {
		if (![excludedSet containsObject:identifier])
			[kept addObject:identifier];
	}
	return kept;
}

+ (BOOL)settingSupportsExceptions:(NSString *)setting {
	return ![setting isEqualToString:@"AllowFindingByPhoneNumber"];
}

@end
