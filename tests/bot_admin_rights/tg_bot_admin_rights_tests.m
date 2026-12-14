#import "tg_bot_admin_rights_tests.h"
#import "TDLib.h"
#import "../../src/TDLibClient/TGBotDerivation.h"

TGTestOutcome TGBotAdminRightsTestWhenALinkAsksForRights(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, !TGBotAdminRightsRequested(nil),
		"a link that names no rights asks for none");
	TGTestExpectTrue(&outcome, !TGBotAdminRightsRequested([TDChatAdministratorRights objectWithJSON:@{}]),
		"an empty set of rights asks for none");
	TGTestExpectTrue(&outcome,
		!TGBotAdminRightsRequested([TDChatAdministratorRights objectWithJSON:@{@"can_invite_users" : @NO, @"can_pin_messages" : @NO}]),
		"rights that are all switched off ask for none");
	TGTestExpectTrue(&outcome,
		TGBotAdminRightsRequested([TDChatAdministratorRights objectWithJSON:@{@"can_pin_messages" : @YES}]),
		"a single right switched on is a request to promote");
	TGTestExpectTrue(&outcome,
		TGBotAdminRightsRequested([TDChatAdministratorRights objectWithJSON:@{@"is_anonymous" : @YES}]),
		"the anonymity flag counts as a right like any other");

	return outcome;
}

TGTestOutcome TGBotAdminRightsTestWhatTheRequestCarries(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGBotAdminRightsRequest(nil) == nil,
		"a missing set of rights makes no request");

	TDChatAdministratorRights *source = [TDChatAdministratorRights objectWithJSON:@{
		@"can_invite_users" : @YES,
		@"is_anonymous" : @YES,
		@"can_send_welcome_messages" : @YES,
	}];
	TDChatAdministratorRights *request = TGBotAdminRightsRequest(source);
	TGTestExpectTrue(&outcome, request.canInviteUsers,
		"a right the link asked for is carried through");
	TGTestExpectTrue(&outcome, request.isAnonymous,
		"the anonymity flag travels with the request");
	TGTestExpectTrue(&outcome, !request.canPinMessages,
		"a right the link left out stays switched off");
	TGTestExpectTrue(&outcome, !request.canSendWelcomeMessages,
		"the request never asks for welcome messages");
	TGTestExpectTrue(&outcome, request != source,
		"the request is a new set of rights, not the link's own");

	return outcome;
}
