#import "tg_business_derivation_tests.h"
#import "TDBusinessOpeningHours.h"
#import "TDBusinessOpeningHoursInterval.h"
#import "TDBusinessAwayMessageSchedule.h"
#import "TDBusinessAwayMessageScheduleCustom.h"
#import "TDBusinessAwayMessageSettings.h"
#import "TDBusinessRecipients.h"
#import "TDBusinessBotRights.h"
#import "TDBusinessLocation.h"
#import "TDInputBusinessStartPage.h"
#import "TDInputFileRemote.h"
#import "TDSticker.h"
#import "../../src/TDLibClient/TGBusinessDerivation.h"

TGTestOutcome TGBusinessDerivationTestOpeningHoursMinutes(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *days = @[
		@{@"open" : @NO},
		@{@"open" : @NO},
		@{@"open" : @YES, @"startMinute" : @60, @"endMinute" : @120},
		@{@"open" : @YES, @"startMinute" : @540, @"endMinute" : @1080},
	];
	TDBusinessOpeningHours *hours = TGBusinessOpeningHoursInput(@"Europe/London", days);
	TGTestExpectEqualInteger(&outcome, hours.openingHours.count, 2,
			"each open day adds one opening hours interval");
	TDBusinessOpeningHoursInterval *first = hours.openingHours[0];
	TGTestExpectEqualInteger(&outcome, first.startMinute, 2 * 24 * 60 + 60,
			"the third day's start is offset by two whole days of minutes");
	TGTestExpectEqualInteger(&outcome, first.endMinute, 2 * 24 * 60 + 120,
			"the third day's end is offset by two whole days of minutes");
	TDBusinessOpeningHoursInterval *second = hours.openingHours[1];
	TGTestExpectEqualInteger(&outcome, second.startMinute, 3 * 24 * 60 + 540,
			"the fourth day's start is offset by three whole days of minutes");
	TGTestExpectTrue(&outcome, [hours.timeZoneId isEqualToString:@"Europe/London"],
			"the opening hours keep the time zone they were given");

	TGTestExpectTrue(&outcome, TGBusinessOpeningHoursInput(@"Europe/London", @[@{@"open" : @NO}]) == nil,
			"no open day builds no opening hours");
	TGTestExpectTrue(&outcome,
			TGBusinessOpeningHoursInput(@"Europe/London", @[@{@"open" : @YES, @"startMinute" : @600, @"endMinute" : @500}]) == nil,
			"an interval that ends before it starts is dropped");

	return outcome;
}

TGTestOutcome TGBusinessDerivationTestAwayScheduleKinds(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDBusinessAwayMessageSchedule *always = TGBusinessAwayScheduleInput(@{@"schedule" : @"always"});
	TGTestExpectTrue(&outcome, always.kind == TDBusinessAwayMessageScheduleKindBusinessAwayMessageScheduleAlways,
			"an always schedule builds the always schedule");

	TDBusinessAwayMessageSchedule *outside = TGBusinessAwayScheduleInput(@{@"schedule" : @"outsideHours"});
	TGTestExpectTrue(&outcome, outside.kind == TDBusinessAwayMessageScheduleKindBusinessAwayMessageScheduleOutsideOfOpeningHours,
			"an outside hours schedule builds the outside of opening hours schedule");

	TDBusinessAwayMessageSchedule *custom = TGBusinessAwayScheduleInput(@{@"schedule" : @"custom", @"startDate" : @1000, @"endDate" : @2000});
	TGTestExpectTrue(&outcome, custom.kind == TDBusinessAwayMessageScheduleKindBusinessAwayMessageScheduleCustom,
			"a custom schedule builds the custom schedule");
	TGTestExpectEqualInteger(&outcome, ((TDBusinessAwayMessageScheduleCustom *)custom).startDate, 1000,
			"the custom schedule keeps its start date");
	TGTestExpectEqualInteger(&outcome, ((TDBusinessAwayMessageScheduleCustom *)custom).endDate, 2000,
			"the custom schedule keeps its end date");

	TGTestExpectTrue(&outcome, TGBusinessAwayScheduleInput(@{@"schedule" : @"sometime"}) == nil,
			"an unknown schedule builds no schedule");
	TGTestExpectTrue(&outcome, TGBusinessAwayInput(@{@"schedule" : @"sometime"}) == nil,
			"away message settings with an unknown schedule build nothing");

	return outcome;
}

TGTestOutcome TGBusinessDerivationTestRecipientsAndRights(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGBusinessRecipientsInput(nil) == nil,
			"no recipients input builds no recipients");

	TDBusinessRecipients *recipients = TGBusinessRecipientsInput(@{
		@"chatIds" : @[@1, @2],
		@"excludedChatIds" : @[@3],
		@"newChats" : @YES,
		@"excludeSelected" : @YES,
	});
	TGTestExpectEqualInteger(&outcome, recipients.chatIds.count, 2,
			"the selected chat ids are kept");
	TGTestExpectEqualInteger(&outcome, recipients.excludedChatIds.count, 1,
			"the excluded chat ids are kept");
	TGTestExpectTrue(&outcome, recipients.selectNewChats && recipients.excludeSelected,
			"the given selection flags are kept");
	TGTestExpectTrue(&outcome, !recipients.selectContacts,
			"a selection flag that is not given stays off");

	TDBusinessBotRights *rights = TGBusinessRightsInput(@{@"canReply" : @YES, @"canManageStories" : @YES});
	TGTestExpectTrue(&outcome, rights.canReply && rights.canManageStories,
			"the given bot rights are kept");
	TGTestExpectTrue(&outcome, !rights.canEditName,
			"a bot right that is not given stays off");

	return outcome;
}

TGTestOutcome TGBusinessDerivationTestStartPageAndLocation(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGBusinessStartPageInput(@"", @"", nil) == nil,
			"an empty start page builds no start page");
	TDInputBusinessStartPage *page = TGBusinessStartPageInput(@"Hello", @"We are open", nil);
	TGTestExpectTrue(&outcome, [page.title isEqualToString:@"Hello"] && [page.message isEqualToString:@"We are open"],
			"the start page keeps its title and message");
	TGTestExpectTrue(&outcome, page.sticker == nil,
			"a start page without a sticker has no sticker");
	TDSticker *remoteSticker = [TDSticker objectWithJSON:@{
		@"@type" : @"sticker",
		@"id" : @0,
		@"sticker" : @{@"@type" : @"file", @"id" : @0, @"remote" : @{@"@type" : @"remoteFile", @"id" : @"abc"}},
	}];
	TDInputBusinessStartPage *withRemote = TGBusinessStartPageInput(@"Hi", @"", remoteSticker);
	TGTestExpectTrue(&outcome, [((TDInputFileRemote *)withRemote.sticker).identifier isEqualToString:@"abc"],
			"a remote sticker keeps its file id");

	TGTestExpectTrue(&outcome, TGBusinessLocationInput(@"", 1, 2, YES) == nil,
			"a location without an address builds no location");
	TDBusinessLocation *located = TGBusinessLocationInput(@"Main St", 51.5, -0.12, YES);
	TGTestExpectTrue(&outcome, located.location != nil && [located.address isEqualToString:@"Main St"],
			"a located address keeps its point");
	TDBusinessLocation *addressOnly = TGBusinessLocationInput(@"Main St", 0, 0, NO);
	TGTestExpectTrue(&outcome, addressOnly.location == nil && [addressOnly.address isEqualToString:@"Main St"],
			"an address without a point has no location point");

	return outcome;
}
