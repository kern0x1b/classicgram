#import "TGMessagesDerivation.h"
#import "TDLib.h"
#import "TGStrings.h"
#import "TGMessageModel.h"

TDFormattedText *TGMessageContentText(TDMessageContent *content) {
	switch (content.kind) {
		case TDMessageContentKindMessageText:
			return ((TDMessageText *)content).text;
		case TDMessageContentKindMessagePollOptionAdded:
			return ((TDMessagePollOptionAdded *)content).text;
		case TDMessageContentKindMessagePollOptionDeleted:
			return ((TDMessagePollOptionDeleted *)content).text;
		case TDMessageContentKindMessageGiftedPremium:
			return ((TDMessageGiftedPremium *)content).text;
		case TDMessageContentKindMessagePremiumGiftCode:
			return ((TDMessagePremiumGiftCode *)content).text;
		case TDMessageContentKindMessageGift:
			return ((TDMessageGift *)content).text;
		case TDMessageContentKindMessageUpgradedGift:
			return ((TDMessageUpgradedGift *)content).text;
		default:
			return nil;
	}
}

TDFormattedText *TGMessageContentCaption(TDMessageContent *content) {
	switch (content.kind) {
		case TDMessageContentKindMessageAnimation:
			return ((TDMessageAnimation *)content).caption;
		case TDMessageContentKindMessageAudio:
			return ((TDMessageAudio *)content).caption;
		case TDMessageContentKindMessageDocument:
			return ((TDMessageDocument *)content).caption;
		case TDMessageContentKindMessagePaidMedia:
			return ((TDMessagePaidMedia *)content).caption;
		case TDMessageContentKindMessagePhoto:
			return ((TDMessagePhoto *)content).caption;
		case TDMessageContentKindMessageVideo:
			return ((TDMessageVideo *)content).caption;
		case TDMessageContentKindMessageVoiceNote:
			return ((TDMessageVoiceNote *)content).caption;
		default:
			return nil;
	}
}

BOOL TGMessagesContainsMessageId(NSArray *messages, int64_t messageId) {
	for (id message in messages) {
		if (![message isKindOfClass:NSDictionary.class])
			continue;
		TDMessage *typed = TGMessageModel(message);
		if (typed && typed.identifier == messageId)
			return YES;
	}
	return NO;
}

TDFormattedText *TGMessagesPlainFormattedText(NSString *text) {
	return [[TDFormattedText alloc] initWithText:text ?: @"" entities:@[]];
}

TDFormattedText *TGMessagesFormattedText(NSString *text, NSArray<TDTextEntity *> *entities) {
	return [[TDFormattedText alloc] initWithText:text ?: @"" entities:entities ?: @[]];
}

TDInputMessageText *TGMessagesTextContent(NSString *text, NSArray<TDTextEntity *> *entities, BOOL clearDraft) {
	return [[TDInputMessageText alloc] initWithText:TGMessagesFormattedText(text, entities)
								 linkPreviewOptions:nil
										 clearDraft:clearDraft];
}

TDInputMessageReplyTo *TGMessagesReplyTo(int64_t replyToId, NSString *quoteText,
	NSArray<TDTextEntity *> *quoteEntities, NSInteger quotePosition) {
	if (replyToId == 0)
		return nil;
	TDInputTextQuote *quote = nil;
	if (quoteText.length)
		quote = [[TDInputTextQuote alloc] initWithText:TGMessagesFormattedText(quoteText, quoteEntities)
											  position:(int32_t)quotePosition];
	return [[TDInputMessageReplyToMessage alloc] initWithMessageId:replyToId
															 quote:quote
												   checklistTaskId:0
													  pollOptionId:@""];
}

NSArray<TDInputChecklistTask *> *TGMessagesInputChecklistTasks(NSArray *tasks) {
	NSMutableArray<TDInputChecklistTask *> *inputTasks = [NSMutableArray arrayWithCapacity:tasks.count];
	for (id task in tasks) {
		if (![task isKindOfClass:NSDictionary.class])
			return nil;
		id identifier = task[@"id"];
		id text = task[@"text"];
		if (![identifier isKindOfClass:NSNumber.class] || ![text isKindOfClass:NSString.class])
			return nil;
		[inputTasks addObject:[[TDInputChecklistTask alloc] initWithIdentifier:[identifier intValue]
																		  text:TGMessagesPlainFormattedText(text)]];
	}
	return inputTasks;
}

TDMessageSchedulingState *TGMessagesSchedulingState(BOOL whenOnline, NSTimeInterval sendDate) {
	if (whenOnline && sendDate <= 0)
		return (TDMessageSchedulingState *)[[TDMessageSchedulingStateSendWhenOnline alloc] init];
	return [[TDMessageSchedulingStateSendAtDate alloc] initWithSendDate:(int32_t)sendDate repeatPeriod:0];
}

NSString *TGQuickReplyContentLabel(TDMessageContentKind kind) {
	switch (kind) {
		case TDMessageContentKindMessagePhoto:
			return TGStr_Message_Photo();
		case TDMessageContentKindMessageVideo:
			return TGStr_Message_Video();
		case TDMessageContentKindMessageAnimation:
			return TGStr_Message_Animation();
		case TDMessageContentKindMessageSticker:
			return TGStr_Message_Sticker();
		case TDMessageContentKindMessageVoiceNote:
			return TGStr_Message_Audio();
		case TDMessageContentKindMessageVideoNote:
			return TGStr_Message_VideoMessage();
		case TDMessageContentKindMessageDocument:
			return TGStr_Message_File();
		case TDMessageContentKindMessageAudio:
			return TGStr_SharedMedia_CategoryOther();
		case TDMessageContentKindMessageContact:
			return TGStr_Message_Contact();
		case TDMessageContentKindMessagePoll:
			return TGStr_Watch_Message_Poll();
		case TDMessageContentKindMessageLocation:
			return TGStr_Message_Location();
		case TDMessageContentKindMessageRichMessage:
			return TGStr_Attachment_Article();
		default:
			return TGStr_Watch_Message_Unsupported();
	}
}

NSString *TGQuickReplyPreview(TDQuickReplyMessage *message) {
	if (!message)
		return @"";
	TDMessageContent *content = message.content;
	NSString *text = TGMessageContentText(content).text ?: TGMessageContentCaption(content).text;
	return text.length ? text : TGQuickReplyContentLabel(content.kind);
}

TDMessageSource *TGMessagesReadSource(NSString *source) {
	if ([source isEqualToString:@"thread"])
		return [[TDMessageSourceMessageThreadHistory alloc] init];
	if ([source isEqualToString:@"forum_topic"])
		return [[TDMessageSourceForumTopicHistory alloc] init];
	if ([source isEqualToString:@"search"])
		return [[TDMessageSourceSearch alloc] init];
	if ([source isEqualToString:@"notification"])
		return [[TDMessageSourceNotification alloc] init];
	if ([source isEqualToString:@"screenshot"])
		return [[TDMessageSourceScreenshot alloc] init];
	return [[TDMessageSourceChatHistory alloc] init];
}

TDChatAction *TGMessagesChatAction(NSString *action) {
	if ([action isEqualToString:@"typing"])
		return [[TDChatActionTyping alloc] init];
	if ([action isEqualToString:@"recordingVoice"])
		return [[TDChatActionRecordingVoiceNote alloc] init];
	if ([action isEqualToString:@"uploadingVoice"])
		return [[TDChatActionUploadingVoiceNote alloc] initWithProgress:0];
	if ([action isEqualToString:@"recordingVideo"])
		return [[TDChatActionRecordingVideo alloc] init];
	if ([action isEqualToString:@"uploadingVideo"])
		return [[TDChatActionUploadingVideo alloc] initWithProgress:0];
	if ([action isEqualToString:@"recordingVideoNote"])
		return [[TDChatActionRecordingVideoNote alloc] init];
	if ([action isEqualToString:@"uploadingVideoNote"])
		return [[TDChatActionUploadingVideoNote alloc] initWithProgress:0];
	if ([action isEqualToString:@"uploadingPhoto"])
		return [[TDChatActionUploadingPhoto alloc] initWithProgress:0];
	if ([action isEqualToString:@"uploadingDocument"])
		return [[TDChatActionUploadingDocument alloc] initWithProgress:0];
	if ([action isEqualToString:@"choosingSticker"])
		return [[TDChatActionChoosingSticker alloc] init];
	if ([action isEqualToString:@"choosingLocation"])
		return [[TDChatActionChoosingLocation alloc] init];
	if ([action isEqualToString:@"choosingContact"])
		return [[TDChatActionChoosingContact alloc] init];
	if ([action isEqualToString:@"cancel"])
		return [[TDChatActionCancel alloc] init];
	return nil;
}
