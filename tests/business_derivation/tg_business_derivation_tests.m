#import "tg_business_derivation_tests.h"
#import "TDBusinessRecipients.h"
#import "TDBusinessBotRights.h"
#import "TDBusinessLocation.h"
#import "TDInputBusinessStartPage.h"
#import "TDInputFileRemote.h"
#import "TDSticker.h"
#import "../../src/TDLibClient/TGBusinessDerivation.h"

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
