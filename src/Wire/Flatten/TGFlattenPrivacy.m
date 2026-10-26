#import "TGFlattenPrivacy.h"
#import "TGStringTruncation.h"
#import "TGFlattenValues.h"
#import "TDUserPrivacySettingRule.h"

static NSString *TGFPString(id value) {
	if (![value isKindOfClass:[NSString class]])
		return @"";
	return value;
}

BOOL TGPrivacyRuleIsModelled(NSString *type) {
	static NSSet *modelled = nil;
	if (!modelled)
		modelled = [NSSet setWithObjects:
				@"userPrivacySettingRuleAllowAll",
			@"userPrivacySettingRuleAllowContacts",
			@"userPrivacySettingRuleRestrictAll",
			@"userPrivacySettingRuleRestrictContacts",
			@"userPrivacySettingRuleAllowUsers",
			@"userPrivacySettingRuleRestrictUsers",
			@"userPrivacySettingRuleAllowChatMembers",
			@"userPrivacySettingRuleRestrictChatMembers",
			@"userPrivacySettingRuleAllowBots",
			@"userPrivacySettingRuleRestrictBots",
			@"userPrivacySettingRuleAllowPremiumUsers", nil];
	return [modelled containsObject:type];
}

NSArray *TGPrivacyExceptionListRemoving(NSArray *list, NSArray *idsToExclude) {
	if (![list isKindOfClass:[NSArray class]] || ![TGFlattenCollectionOf(list) count])
		return list ?: [NSArray array];
	if (![idsToExclude isKindOfClass:[NSArray class]] || ![TGFlattenCollectionOf(idsToExclude) count])
		return list;
	NSSet *excludeSet = [NSSet setWithArray:idsToExclude];
	NSMutableArray *result = [NSMutableArray arrayWithCapacity:[TGFlattenCollectionOf(list) count]];
	for (id value in TGFlattenCollectionOf(list)) {
		if (![excludeSet containsObject:value])
			[result addObject:value];
	}
	return result;
}

static NSArray *TGPrivacyExceptionRuleKinds(void) {
	return @[
		@"userPrivacySettingRuleRestrictUsers",
		@"userPrivacySettingRuleRestrictChatMembers",
		@"userPrivacySettingRuleRestrictBots",
		@"userPrivacySettingRuleAllowUsers",
		@"userPrivacySettingRuleAllowChatMembers",
		@"userPrivacySettingRuleAllowBots",
		@"userPrivacySettingRuleAllowPremiumUsers",
	];
}

NSDictionary *TGPrivacyRuleDictForType(NSString *type,
	NSArray *allowedUserIds,
	NSArray *restrictedUserIds,
	NSArray *allowedChatIds,
	NSArray *restrictedChatIds,
	BOOL allowBots,
	BOOL restrictBots,
	BOOL allowPremiumUsers) {
	if (TDUserPrivacySettingRuleKindForTypeName(type) == TDUserPrivacySettingRuleKindUserPrivacySettingRuleRestrictUsers)
		return ([restrictedUserIds isKindOfClass:[NSArray class]] && [TGFlattenCollectionOf(restrictedUserIds) count])
			? @{@"@type" : type, @"user_ids" : restrictedUserIds}
			: nil;
	if (TDUserPrivacySettingRuleKindForTypeName(type) == TDUserPrivacySettingRuleKindUserPrivacySettingRuleRestrictChatMembers)
		return ([restrictedChatIds isKindOfClass:[NSArray class]] && [TGFlattenCollectionOf(restrictedChatIds) count])
			? @{@"@type" : type, @"chat_ids" : restrictedChatIds}
			: nil;
	if (TDUserPrivacySettingRuleKindForTypeName(type) == TDUserPrivacySettingRuleKindUserPrivacySettingRuleRestrictBots)
		return restrictBots ? @{@"@type" : type} : nil;
	if (TDUserPrivacySettingRuleKindForTypeName(type) == TDUserPrivacySettingRuleKindUserPrivacySettingRuleAllowUsers)
		return ([allowedUserIds isKindOfClass:[NSArray class]] && [TGFlattenCollectionOf(allowedUserIds) count])
			? @{@"@type" : type, @"user_ids" : allowedUserIds}
			: nil;
	if (TDUserPrivacySettingRuleKindForTypeName(type) == TDUserPrivacySettingRuleKindUserPrivacySettingRuleAllowChatMembers)
		return ([allowedChatIds isKindOfClass:[NSArray class]] && [TGFlattenCollectionOf(allowedChatIds) count])
			? @{@"@type" : type, @"chat_ids" : allowedChatIds}
			: nil;
	if (TDUserPrivacySettingRuleKindForTypeName(type) == TDUserPrivacySettingRuleKindUserPrivacySettingRuleAllowBots)
		return allowBots ? @{@"@type" : type} : nil;
	if (TDUserPrivacySettingRuleKindForTypeName(type) == TDUserPrivacySettingRuleKindUserPrivacySettingRuleAllowPremiumUsers)
		return allowPremiumUsers ? @{@"@type" : type} : nil;
	return nil;
}

NSArray *TGPrivacyRebuiltRules(NSArray *currentRules,
	NSString *baseType,
	NSArray *allowedUserIds,
	NSArray *restrictedUserIds,
	NSArray *allowedChatIds,
	NSArray *restrictedChatIds,
	BOOL allowBots,
	BOOL restrictBots,
	BOOL allowPremiumUsers) {
	NSArray *exceptionKinds = TGPrivacyExceptionRuleKinds();
	NSMutableSet *emitted = [NSMutableSet set];
	NSMutableArray *rules = [NSMutableArray array];

	for (id entry in TGFlattenCollectionOf([currentRules isKindOfClass:[NSArray class]] ? currentRules : @[])) {
		if (![entry isKindOfClass:[NSDictionary class]])
			continue;
		NSDictionary *rule = entry;
		NSString *type = [TGFlattenDictOf(rule)[@"@type"] isKindOfClass:[NSString class]] ? TGFlattenDictOf(rule)[@"@type"] : @"";
		if (![exceptionKinds containsObject:type]) {
			if (!TGPrivacyRuleIsModelled(type))
				[rules addObject:rule];
			continue;
		}
		if ([emitted containsObject:type])
			continue;
		[emitted addObject:type];
		NSDictionary *rebuilt = TGPrivacyRuleDictForType(type, allowedUserIds, restrictedUserIds,
			allowedChatIds, restrictedChatIds, allowBots, restrictBots, allowPremiumUsers);
		if (rebuilt)
			[rules addObject:rebuilt];
	}

	for (NSString *type in TGFlattenCollectionOf(exceptionKinds)) {
		if ([emitted containsObject:type])
			continue;
		NSDictionary *rebuilt = TGPrivacyRuleDictForType(type, allowedUserIds, restrictedUserIds,
			allowedChatIds, restrictedChatIds, allowBots, restrictBots, allowPremiumUsers);
		if (rebuilt)
			[rules addObject:rebuilt];
	}

	[rules addObject:@{@"@type" : TGFlattenLength(baseType) ? baseType : @"userPrivacySettingRuleRestrictAll"}];
	return rules;
}

BOOL TGPrivacySettingSupportsExceptions(NSString *setting) {
	return ![TGFlattenStringOf(setting) isEqualToString:@"AllowFindingByPhoneNumber"];
}

NSString *TGPrivacyReportReasonType(NSString *reason) {
	NSArray *known = @[ @"spam", @"violence", @"pornography", @"childAbuse",
		@"copyright", @"unrelatedLocation", @"fake",
		@"illegalDrugs", @"personalDetails", @"custom" ];
	NSString *name = [TGFPString(reason) length] ? reason : @"custom";
	if (![known containsObject:name])
		name = @"custom";
	return [NSString stringWithFormat:@"reportReason%@",
		TGStringWithFirstCharacterUppercased(name)];
}
