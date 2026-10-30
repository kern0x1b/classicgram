#import "tg_notification_catalog_tests.h"
#import "TGNotificationCatalog.h"
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

static NSDictionary *TGNotificationCatalogTestKeyboardInfo(void) {
	return @{
		@"UIKeyboardFrameEndUserInfoKey" : [NSValue valueWithCGRect:CGRectMake(0, 216, 320, 216)],
		@"UIKeyboardAnimationDurationUserInfoKey" : @0.25,
		@"UIKeyboardAnimationCurveUserInfoKey" : @7,
	};
}

static void TGNotificationCatalogTestPostKeyboardShow(NSDictionary *info) {
	[[NSNotificationCenter defaultCenter] postNotificationName:UIKeyboardWillShowNotification object:nil userInfo:info];
}

TGTestOutcome TGNotificationCatalogTestCompletePayloadReachesBlock(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	__block BOOL delivered = NO;
	__block CGRect frame = CGRectZero;
	__block double duration = 0;
	__block long long curve = 0;
	TGNotificationCatalogSetFaultHandler(nil);
	id token = [TGKeyboardWillShow observe:^(TGKeyboardWillShowPayload *payload) {
		delivered = YES;
		frame = payload.frame;
		duration = payload.duration;
		curve = payload.curve;
	}];
	TGNotificationCatalogTestPostKeyboardShow(TGNotificationCatalogTestKeyboardInfo());
	[[NSNotificationCenter defaultCenter] removeObserver:token];

	TGTestExpectTrue(&outcome, delivered, "a complete payload must reach its block");
	TGTestExpectTrue(&outcome, CGRectEqualToRect(frame, CGRectMake(0, 216, 320, 216)),
		"the frame field must carry the frame");
	TGTestExpectEqualDouble(&outcome, duration, 0.25, 0.0001, "the duration field must carry the duration");
	TGTestExpectEqualLongLong(&outcome, curve, 7, "the curve field must carry the curve");
	return outcome;
}

TGTestOutcome TGNotificationCatalogTestMissingFieldSkipsBlockAndReports(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	__block BOOL delivered = NO;
	__block NSString *reportedField = nil;
	TGNotificationCatalogSetFaultHandler(^(TGNotificationCatalogFaultKind kind, NSString *notification, NSString *field, NSString *reason) {
		reportedField = field;
	});
	id token = [TGKeyboardWillShow observe:^(TGKeyboardWillShowPayload *payload) {
		delivered = YES;
	}];
	NSMutableDictionary *info = [TGNotificationCatalogTestKeyboardInfo() mutableCopy];
	[info removeObjectForKey:@"UIKeyboardFrameEndUserInfoKey"];
	TGNotificationCatalogTestPostKeyboardShow(info);
	[[NSNotificationCenter defaultCenter] removeObserver:token];
	TGNotificationCatalogSetFaultHandler(nil);

	TGTestExpectTrue(&outcome, !delivered, "a payload with a missing field must not reach its block");
	TGTestExpectTrue(&outcome, [reportedField isEqualToString:@"UIKeyboardFrameEndUserInfoKey"],
		"the missing field must be reported by its key");
	return outcome;
}

TGTestOutcome TGNotificationCatalogTestMistypedFieldSkipsBlockAndReports(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	__block BOOL delivered = NO;
	__block NSString *reportedField = nil;
	TGNotificationCatalogSetFaultHandler(^(TGNotificationCatalogFaultKind kind, NSString *notification, NSString *field, NSString *reason) {
		reportedField = field;
	});
	id token = [TGKeyboardWillShow observe:^(TGKeyboardWillShowPayload *payload) {
		delivered = YES;
	}];
	NSMutableDictionary *info = [TGNotificationCatalogTestKeyboardInfo() mutableCopy];
	info[@"UIKeyboardAnimationDurationUserInfoKey"] = @"0.25";
	TGNotificationCatalogTestPostKeyboardShow(info);
	[[NSNotificationCenter defaultCenter] removeObserver:token];
	TGNotificationCatalogSetFaultHandler(nil);

	TGTestExpectTrue(&outcome, !delivered, "a payload with a mistyped field must not reach its block");
	TGTestExpectTrue(&outcome, [reportedField isEqualToString:@"UIKeyboardAnimationDurationUserInfoKey"],
		"the mistyped field must be reported by its key");
	return outcome;
}
