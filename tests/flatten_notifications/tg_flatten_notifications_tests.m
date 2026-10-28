#import "tg_flatten_notifications_tests.h"
#import "../../src/Wire/Flatten/TGFlattenNotifications.h"
#import "../../src/TDLibClient/TGClient+Notifications.h"
#import <Foundation/Foundation.h>

TGTestOutcome TGFlattenNotificationsTestScopeTypeMapsGroupsChannelsAndDefault(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGNotifScopeType(@"groups") isEqualToString:@"notificationSettingsScopeGroupChats"],
			"\"groups\" must map to notificationSettingsScopeGroupChats");
	TGTestExpectTrue(&outcome,
			[TGNotifScopeType(@"channels") isEqualToString:@"notificationSettingsScopeChannelChats"],
			"\"channels\" must map to notificationSettingsScopeChannelChats");
	TGTestExpectTrue(&outcome,
			[TGNotifScopeType(@"users") isEqualToString:@"notificationSettingsScopePrivateChats"],
			"any other scope name must fall back to notificationSettingsScopePrivateChats");
	TGTestExpectTrue(&outcome,
			[TGNotifScopeType(nil) isEqualToString:@"notificationSettingsScopePrivateChats"],
			"a nil scope must fall back to notificationSettingsScopePrivateChats, not crash");

	return outcome;
}

TGTestOutcome TGFlattenNotificationsTestPickPrefersChangesOverCurrentAndFallsBackToZero(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *current = @{@"soundId" : @5};
	NSDictionary *changesWithNumber = @{@"soundId" : @9};
	NSDictionary *changesWithoutKey = @{};

	TGTestExpectEqualInteger(&outcome,
			[TGNotifPick(changesWithNumber, current, @"soundId") integerValue], 9,
			"a numeric value present in changes must win over the current value");
	TGTestExpectEqualInteger(&outcome,
			[TGNotifPick(changesWithoutKey, current, @"soundId") integerValue], 5,
			"when changes has no value for the key, the current value must be kept");
	TGTestExpectEqualInteger(&outcome,
			[TGNotifPick(changesWithoutKey, @{}, @"soundId") integerValue], 0,
			"when neither changes nor current has the key, the result must default to 0");
	TGTestExpectEqualInteger(&outcome,
			[TGNotifPick(@{@"soundId" : @"not a number"}, current, @"soundId") integerValue], 5,
			"a non-numeric value in changes must not override the current value");
	TGTestExpectEqualInteger(&outcome,
			[TGNotifPick((NSDictionary *)@"not a dictionary", current, @"soundId") integerValue], 5,
			"a non-dictionary changes argument must not crash and must fall back to current");

	return outcome;
}
