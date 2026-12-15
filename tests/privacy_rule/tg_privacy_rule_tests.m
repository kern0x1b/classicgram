#import "tg_privacy_rule_tests.h"
#import "TDFixtures.h"
#import "../../src/Wire/Flatten/TGPrivacyRule.h"
#import "TDUserPrivacySettingRule.h"
#import "TDUserPrivacySettingRuleAllowAll.h"
#import "TDUserPrivacySettingRuleAllowUsers.h"
#import "TDUserPrivacySettingRuleRestrictUsers.h"
#import "TDUserPrivacySettingRules.h"

static TDUserPrivacySettingRules *TGPrivacyRuleTestRules(NSArray *rules) {
	return [TDUserPrivacySettingRules objectWithJSON:TDFixtureJSON(@"userPrivacySettingRules", @{ @"rules" : rules})];
}

static NSDictionary *TGPrivacyRuleTestRule(NSString *type) {
	return @{@"@type" : type};
}

static NSDictionary *TGPrivacyRuleTestUsers(NSString *type, NSArray *userIds) {
	return @{@"@type" : type, @"user_ids" : userIds};
}

static NSDictionary *TGPrivacyRuleTestChats(NSString *type, NSArray *chatIds) {
	return @{@"@type" : type, @"chat_ids" : chatIds};
}

static TGPrivacyRule *TGPrivacyRuleTestEdit(TGPrivacyBaseValue value, NSArray *allowedUsers, NSArray *restrictedUsers,
		BOOL allowBots, BOOL restrictBots, BOOL allowPremiumUsers) {
	return [[TGPrivacyRule alloc] initWithValue:value
								 allowedUserIds:allowedUsers
							  restrictedUserIds:restrictedUsers
								 allowedChatIds:@[]
							  restrictedChatIds:@[]
									  allowBots:allowBots
								   restrictBots:restrictBots
							  allowPremiumUsers:allowPremiumUsers];
}

TGTestOutcome TGPrivacyRuleTestDecodeReadsEveryListAndFlag(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGPrivacyRule *rule = [TGPrivacyRule ruleFromRules:TGPrivacyRuleTestRules(@[
		TGPrivacyRuleTestUsers(@"userPrivacySettingRuleAllowUsers", @[@1, @2]),
		TGPrivacyRuleTestUsers(@"userPrivacySettingRuleRestrictUsers", @[@3]),
		TGPrivacyRuleTestChats(@"userPrivacySettingRuleAllowChatMembers", @[@-100]),
		TGPrivacyRuleTestChats(@"userPrivacySettingRuleRestrictChatMembers", @[@-200]),
		TGPrivacyRuleTestRule(@"userPrivacySettingRuleAllowBots"),
		TGPrivacyRuleTestRule(@"userPrivacySettingRuleRestrictBots"),
		TGPrivacyRuleTestRule(@"userPrivacySettingRuleAllowPremiumUsers"),
		TGPrivacyRuleTestRule(@"userPrivacySettingRuleAllowContacts"),
	])];

	TGTestExpectTrue(&outcome, rule.value == TGPrivacyBaseValueContacts,
			"the base rule must decode to contacts");
	TGTestExpectEqualInteger(&outcome, rule.allowedUserIds.count, 2,
			"every allowed user must decode");
	TGTestExpectEqualLongLong(&outcome, [rule.allowedUserIds[1] longLongValue], 2,
			"allowed user ids must keep their order");
	TGTestExpectEqualLongLong(&outcome, [rule.restrictedUserIds[0] longLongValue], 3,
			"restricted user ids must decode");
	TGTestExpectEqualLongLong(&outcome, [rule.allowedChatIds[0] longLongValue], -100,
			"allowed chat ids must decode");
	TGTestExpectEqualLongLong(&outcome, [rule.restrictedChatIds[0] longLongValue], -200,
			"restricted chat ids must decode");
	TGTestExpectTrue(&outcome, rule.allowBots && rule.restrictBots && rule.allowPremiumUsers,
			"the bot and premium flags must decode");

	return outcome;
}

TGTestOutcome TGPrivacyRuleTestBaseValueMapsEachBaseKind(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *everybody = [TGPrivacyRule ruleFromRules:TGPrivacyRuleTestRules(@[
		TGPrivacyRuleTestRule(@"userPrivacySettingRuleAllowAll"),
	])].value;
	NSString *nobodyByRestrictAll = [TGPrivacyRule ruleFromRules:TGPrivacyRuleTestRules(@[
		TGPrivacyRuleTestRule(@"userPrivacySettingRuleRestrictAll"),
	])].value;
	NSString *nobodyByRestrictContacts = [TGPrivacyRule ruleFromRules:TGPrivacyRuleTestRules(@[
		TGPrivacyRuleTestRule(@"userPrivacySettingRuleRestrictContacts"),
	])].value;
	NSString *contacts = [TGPrivacyRule ruleFromRules:TGPrivacyRuleTestRules(@[
		TGPrivacyRuleTestRule(@"userPrivacySettingRuleAllowContacts"),
	])].value;

	TGTestExpectTrue(&outcome, everybody == TGPrivacyBaseValueEverybody,
			"AllowAll must read as everybody");
	TGTestExpectTrue(&outcome, nobodyByRestrictAll == TGPrivacyBaseValueNobody,
			"RestrictAll must read as nobody");
	TGTestExpectTrue(&outcome, nobodyByRestrictContacts == TGPrivacyBaseValueNobody,
			"RestrictContacts must read as nobody");
	TGTestExpectTrue(&outcome, contacts == TGPrivacyBaseValueContacts,
			"AllowContacts must read as contacts");

	return outcome;
}

TGTestOutcome TGPrivacyRuleTestFirstBaseRuleWins(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGPrivacyRule *rule = [TGPrivacyRule ruleFromRules:TGPrivacyRuleTestRules(@[
		TGPrivacyRuleTestRule(@"userPrivacySettingRuleAllowContacts"),
		TGPrivacyRuleTestRule(@"userPrivacySettingRuleAllowAll"),
	])];

	TGTestExpectTrue(&outcome, rule.value == TGPrivacyBaseValueContacts,
			"when two base rules come back the first one must win");

	return outcome;
}

TGTestOutcome TGPrivacyRuleTestMissingBaseRuleLeavesValueNil(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGPrivacyRule *rule = [TGPrivacyRule ruleFromRules:TGPrivacyRuleTestRules(@[
		TGPrivacyRuleTestUsers(@"userPrivacySettingRuleAllowUsers", @[@1]),
	])];

	TGTestExpectTrue(&outcome, rule.value == TGPrivacyBaseValueUnknown,
			"a rule set without a base rule must leave the value unset, not guess one");
	TGTestExpectEqualInteger(&outcome, rule.allowedUserIds.count, 1,
			"the exceptions must still decode without a base rule");

	return outcome;
}

TGTestOutcome TGPrivacyRuleTestApplyingWritesBaseAndExceptionsWithBaseLast(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDUserPrivacySettingRules *current = TGPrivacyRuleTestRules(@[
		TGPrivacyRuleTestRule(@"userPrivacySettingRuleAllowAll"),
	]);
	TDUserPrivacySettingRules *rules = [TGPrivacyRule rulesApplying:TGPrivacyRuleTestEdit(TGPrivacyBaseValueContacts, @[@5], @[@6], NO, NO, NO)
														  toCurrent:current];

	TGTestExpectEqualInteger(&outcome, rules.rules.count, 3,
			"restrict users, allow users and the base rule must be written");
	TGTestExpectTrue(&outcome,
			rules.rules[0].kind == TDUserPrivacySettingRuleKindUserPrivacySettingRuleRestrictUsers,
			"a missing restriction must be written before the allowances");
	TGTestExpectEqualLongLong(&outcome, [((TDUserPrivacySettingRuleRestrictUsers *)rules.rules[0]).userIds[0] longLongValue], 6,
			"the restricted user must be the one written");
	TGTestExpectTrue(&outcome,
			rules.rules[1].kind == TDUserPrivacySettingRuleKindUserPrivacySettingRuleAllowUsers,
			"the allowed user rule must follow");
	TGTestExpectEqualLongLong(&outcome, [((TDUserPrivacySettingRuleAllowUsers *)rules.rules[1]).userIds[0] longLongValue], 5,
			"the allowed user must be the one written");
	TGTestExpectTrue(&outcome,
			rules.rules[2].kind == TDUserPrivacySettingRuleKindUserPrivacySettingRuleAllowContacts,
			"the base rule must always be last");

	return outcome;
}

TGTestOutcome TGPrivacyRuleTestApplyingKeepsExistingOrderAndUnmodelledRules(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDUserPrivacySettingRule *unmodelled = [[TDUserPrivacySettingRule alloc] init];
	TDUserPrivacySettingRules *current = [[TDUserPrivacySettingRules alloc] initWithRules:@[
		[TDUserPrivacySettingRule objectWithJSON:TGPrivacyRuleTestUsers(@"userPrivacySettingRuleAllowUsers", @[@1])],
		unmodelled,
		[TDUserPrivacySettingRule objectWithJSON:TGPrivacyRuleTestUsers(@"userPrivacySettingRuleRestrictUsers", @[@2])],
		[[TDUserPrivacySettingRuleAllowAll alloc] init],
	]];

	TDUserPrivacySettingRules *rules = [TGPrivacyRule rulesApplying:TGPrivacyRuleTestEdit(TGPrivacyBaseValueNobody, @[@7], @[], NO, NO, NO)
														  toCurrent:current];

	TGTestExpectEqualInteger(&outcome, rules.rules.count, 3,
			"the emptied restriction must be dropped and the rest kept");
	TGTestExpectEqualLongLong(&outcome, [((TDUserPrivacySettingRuleAllowUsers *)rules.rules[0]).userIds[0] longLongValue], 7,
			"the rewritten allowance must stay in the position of the first one");
	TGTestExpectTrue(&outcome, rules.rules[1] == unmodelled,
			"a rule this client does not model must be kept in place");
	TGTestExpectTrue(&outcome,
			rules.rules[2].kind == TDUserPrivacySettingRuleKindUserPrivacySettingRuleRestrictAll,
			"the base rule must be rewritten to nobody and be last");

	return outcome;
}

TGTestOutcome TGPrivacyRuleTestApplyingCollapsesDuplicateExceptions(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDUserPrivacySettingRules *current = TGPrivacyRuleTestRules(@[
		TGPrivacyRuleTestUsers(@"userPrivacySettingRuleRestrictUsers", @[@1]),
		TGPrivacyRuleTestUsers(@"userPrivacySettingRuleRestrictUsers", @[@2]),
		TGPrivacyRuleTestRule(@"userPrivacySettingRuleRestrictAll"),
	]);
	TDUserPrivacySettingRules *rules = [TGPrivacyRule rulesApplying:TGPrivacyRuleTestEdit(TGPrivacyBaseValueEverybody, @[], @[@9], NO, NO, NO)
														  toCurrent:current];

	TGTestExpectEqualInteger(&outcome, rules.rules.count, 2,
			"a repeated exception must be written once");
	TGTestExpectEqualLongLong(&outcome, [((TDUserPrivacySettingRuleRestrictUsers *)rules.rules[0]).userIds[0] longLongValue], 9,
			"the single restriction must carry the new ids");

	return outcome;
}

TGTestOutcome TGPrivacyRuleTestApplyingWritesBotsAndPremiumFlags(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDUserPrivacySettingRules *current = TGPrivacyRuleTestRules(@[
		TGPrivacyRuleTestRule(@"userPrivacySettingRuleRestrictBots"),
	]);
	TDUserPrivacySettingRules *rules = [TGPrivacyRule rulesApplying:TGPrivacyRuleTestEdit(TGPrivacyBaseValueContacts, @[], @[], YES, NO, YES)
														  toCurrent:current];

	TGTestExpectEqualInteger(&outcome, rules.rules.count, 3,
			"the bot allowance, the premium allowance and the base rule must be written");
	TGTestExpectTrue(&outcome,
			rules.rules[0].kind == TDUserPrivacySettingRuleKindUserPrivacySettingRuleAllowBots,
			"the bot allowance must replace the restriction");
	TGTestExpectTrue(&outcome,
			rules.rules[1].kind == TDUserPrivacySettingRuleKindUserPrivacySettingRuleAllowPremiumUsers,
			"the premium allowance must follow");
	TGTestExpectTrue(&outcome,
			rules.rules[2].kind == TDUserPrivacySettingRuleKindUserPrivacySettingRuleAllowContacts,
			"the base rule must be last");

	return outcome;
}

TGTestOutcome TGPrivacyRuleTestApplyingRefusesAnUnknownValue(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDUserPrivacySettingRules *rules = [TGPrivacyRule rulesApplying:TGPrivacyRuleTestEdit(TGPrivacyBaseValueUnknown, @[], @[], NO, NO, NO)
														  toCurrent:TGPrivacyRuleTestRules(@[])];

	TGTestExpectTrue(&outcome, rules == nil,
			"a value that is not a base rule must not be written as nobody");

	return outcome;
}

TGTestOutcome TGPrivacyRuleTestIdsRemovingKeepsTheOrderOfTheRest(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray<NSNumber *> *kept = [TGPrivacyRule idsRemoving:@[@2, @4] from:@[@1, @2, @3, @4, @5]];
	NSArray<NSNumber *> *unchanged = [TGPrivacyRule idsRemoving:@[] from:@[@1]];

	TGTestExpectEqualInteger(&outcome, kept.count, 3,
			"the excluded ids must be removed");
	TGTestExpectEqualLongLong(&outcome, [kept[0] longLongValue], 1,
			"the first kept id must stay first");
	TGTestExpectEqualLongLong(&outcome, [kept[2] longLongValue], 5,
			"the last kept id must stay last");
	TGTestExpectEqualInteger(&outcome, unchanged.count, 1,
			"removing nothing must keep every id");

	return outcome;
}

TGTestOutcome TGPrivacyRuleTestFindingByPhoneNumberSupportsNoExceptions(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, ![TGPrivacyRule settingSupportsExceptions:@"AllowFindingByPhoneNumber"],
			"finding by phone number has no exception lists");
	TGTestExpectTrue(&outcome, [TGPrivacyRule settingSupportsExceptions:@"ShowStatus"],
			"every other setting keeps its exception lists");

	return outcome;
}
