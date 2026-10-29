#import "tg_message_presentation_tests.h"

#import "TDLib.h"

#import <Foundation/Foundation.h>

static NSString *const TGMessagePresentationTestNewMessageUpdate = @"{\"@type\":\"updateNewMessage\",\"message\":{\"@type\":\"message\",\"id\":\"2097152\",\"sender_id\":{\"@type\":\"messageSenderUser\",\"user_id\":\"7000000002\"},\"receiver_id\":{\"@type\":\"messageSenderUser\",\"user_id\":\"7000000001\"},\"chat_id\":\"7000000002\",\"sending_state\":null,\"scheduling_state\":null,\"is_outgoing\":false,\"is_pinned\":false,\"is_from_offline\":false,\"can_be_saved\":true,\"has_timestamped_media\":false,\"is_channel_post\":false,\"is_paid_star_suggested_post\":false,\"is_paid_gram_suggested_post\":false,\"contains_unread_mention\":false,\"contains_unread_poll_votes\":false,\"date\":1793000020,\"edit_date\":0,\"forward_info\":null,\"import_info\":null,\"interaction_info\":null,\"unread_reactions\":[],\"fact_check\":null,\"suggested_post_info\":null,\"reply_to\":null,\"topic_id\":null,\"self_destruct_type\":null,\"self_destruct_in\":0,\"auto_delete_in\":0,\"via_bot_user_id\":\"0\",\"sender_business_bot_user_id\":\"0\",\"sender_boost_count\":0,\"sender_tag\":\"\",\"paid_message_star_count\":\"0\",\"content\":{\"@type\":\"messageText\",\"text\":{\"@type\":\"formattedText\",\"text\":\"Are you there?\",\"entities\":[]},\"link_preview\":null,\"link_preview_options\":null}}}";

static NSDictionary *TGMessagePresentationTestUpdate(void) {
	NSData *data = [TGMessagePresentationTestNewMessageUpdate dataUsingEncoding:NSUTF8StringEncoding];
	return [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
}

TGTestOutcome TGMessagePresentationTestUpdateNewMessageHasATypedMessage(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSDictionary *update = TGMessagePresentationTestUpdate();
	TDMessage *message = [TDMessage objectWithJSON:update[@"message"]];

	TGTestExpectTrue(&outcome, [update[@"@type"] isEqualToString:@"updateNewMessage"],
		"the fixture is a real updateNewMessage update");
	TGTestExpectTrue(&outcome, message != nil, "the message of a real updateNewMessage parses as a TDMessage");
	TGTestExpectEqualInteger(&outcome, message.identifier, 2097152, "the typed message keeps the id of the update");
	return outcome;
}

TGTestOutcome TGMessagePresentationTestMessageWithoutTypeIsNotTyped(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGTestExpectTrue(&outcome, [TDMessage objectWithJSON:@{@"id" : @2097152}] == nil,
		"a message without @type is not typed");
	return outcome;
}
