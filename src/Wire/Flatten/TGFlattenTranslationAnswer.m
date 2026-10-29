#import "TGFlattenTranslationAnswer.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDLib.h"

static NSString *TGFlattenTranslationEntityKind(TDTextEntityType *type) {
	switch (type.kind) {
		case TDTextEntityTypeKindTextEntityTypeBankCardNumber: return @"BankCardNumber";
		case TDTextEntityTypeKindTextEntityTypeBlockQuote: return @"BlockQuote";
		case TDTextEntityTypeKindTextEntityTypeBold: return @"Bold";
		case TDTextEntityTypeKindTextEntityTypeBotCommand: return @"BotCommand";
		case TDTextEntityTypeKindTextEntityTypeCashtag: return @"Cashtag";
		case TDTextEntityTypeKindTextEntityTypeCode: return @"Code";
		case TDTextEntityTypeKindTextEntityTypeCustomEmoji: return @"CustomEmoji";
		case TDTextEntityTypeKindTextEntityTypeDateTime: return @"DateTime";
		case TDTextEntityTypeKindTextEntityTypeEmailAddress: return @"EmailAddress";
		case TDTextEntityTypeKindTextEntityTypeExpandableBlockQuote: return @"ExpandableBlockQuote";
		case TDTextEntityTypeKindTextEntityTypeHashtag: return @"Hashtag";
		case TDTextEntityTypeKindTextEntityTypeItalic: return @"Italic";
		case TDTextEntityTypeKindTextEntityTypeMediaTimestamp: return @"MediaTimestamp";
		case TDTextEntityTypeKindTextEntityTypeMention: return @"Mention";
		case TDTextEntityTypeKindTextEntityTypeMentionName: return @"MentionName";
		case TDTextEntityTypeKindTextEntityTypePhoneNumber: return @"PhoneNumber";
		case TDTextEntityTypeKindTextEntityTypePre: return @"Pre";
		case TDTextEntityTypeKindTextEntityTypePreCode: return @"PreCode";
		case TDTextEntityTypeKindTextEntityTypeSpoiler: return @"Spoiler";
		case TDTextEntityTypeKindTextEntityTypeStrikethrough: return @"Strikethrough";
		case TDTextEntityTypeKindTextEntityTypeTextUrl: return @"TextUrl";
		case TDTextEntityTypeKindTextEntityTypeUnderline: return @"Underline";
		case TDTextEntityTypeKindTextEntityTypeUrl: return @"Url";
		case TDTextEntityTypeKindUnknown: {
			NSString *name = type.typeName;
			return [name hasPrefix:@"textEntityType"] ? [name substringFromIndex:14] : name;
		}
	}
	return @"";
}

static NSDictionary *TGFlattenTranslationEntity(TDTextEntity *entity) {
	TDTextEntityType *type = entity.type;
	NSString *kind = TGFlattenTranslationEntityKind(type);
	if (!kind.length)
		return nil;
	NSString *url = @"";
	NSString *language = @"";
	NSNumber *userId = @0;
	NSNumber *timestamp = @0;
	NSNumber *customEmojiId = @0;
	if ([type isKindOfClass:TDTextEntityTypeTextUrl.class])
		url = ((TDTextEntityTypeTextUrl *)type).url;
	if ([type isKindOfClass:TDTextEntityTypePreCode.class])
		language = ((TDTextEntityTypePreCode *)type).language;
	if ([type isKindOfClass:TDTextEntityTypeMentionName.class])
		userId = @(((TDTextEntityTypeMentionName *)type).userId);
	if ([type isKindOfClass:TDTextEntityTypeCustomEmoji.class])
		customEmojiId = @(((TDTextEntityTypeCustomEmoji *)type).customEmojiId);
	if ([type isKindOfClass:TDTextEntityTypeMediaTimestamp.class])
		timestamp = @(((TDTextEntityTypeMediaTimestamp *)type).mediaTimestamp);
	if ([type isKindOfClass:TDTextEntityTypeDateTime.class])
		timestamp = @(((TDTextEntityTypeDateTime *)type).unixTime);
	return @{
		@"kind" : kind,
		@"offset" : @(entity.offset),
		@"length" : @(entity.length),
		@"url" : url,
		@"userId" : userId,
		@"language" : language,
		@"timestamp" : timestamp,
		@"customEmojiId" : customEmojiId,
	};
}

NSArray *TGFlattenTranslationEntities(NSArray<TDTextEntity *> *entities) {
	NSMutableArray *out = [NSMutableArray arrayWithCapacity:entities.count];
	for (TDTextEntity *entity in entities) {
		NSDictionary *flat = TGFlattenTranslationEntity(entity);
		if (flat)
			[out addObject:flat];
	}
	return out;
}

TDSpeechRecognitionResult *TGTranscriptOfMessage(TDMessage *message) {
	TDSpeechRecognitionResult *result = nil;
	if ([message.content isKindOfClass:TDMessageVoiceNote.class])
		result = ((TDMessageVoiceNote *)message.content).voiceNote.speechRecognitionResult;
	else if ([message.content isKindOfClass:TDMessageVideoNote.class])
		result = ((TDMessageVideoNote *)message.content).videoNote.speechRecognitionResult;
	switch (result.kind) {
		case TDSpeechRecognitionResultKindSpeechRecognitionResultText:
		case TDSpeechRecognitionResultKindSpeechRecognitionResultPending:
		case TDSpeechRecognitionResultKindSpeechRecognitionResultError:
			return result;
		default:
			return nil;
	}
}

NSString *TGTranscriptText(TDSpeechRecognitionResult *result) {
	switch (result.kind) {
		case TDSpeechRecognitionResultKindSpeechRecognitionResultText:
			return ((TDSpeechRecognitionResultText *)result).text ?: @"";
		case TDSpeechRecognitionResultKindSpeechRecognitionResultPending:
			return ((TDSpeechRecognitionResultPending *)result).partialText ?: @"";
		default:
			return @"";
	}
}

NSString *TGTranscriptErrorText(TDSpeechRecognitionResult *result) {
	if (result.kind != TDSpeechRecognitionResultKindSpeechRecognitionResultError)
		return @"";
	NSString *failure = ((TDSpeechRecognitionResultError *)result).error.message;
	return failure.length ? failure : TGStr_Message_AudioTranscription_ErrorEmpty();
}

NSString *TGFlattenTranslationErrorMessage(TDError *error) {
	NSString *message = error.message;
	return message.length ? message : TGStr_TDLib_RequestFailed();
}
