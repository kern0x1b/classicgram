#import "TGFlattenTranslationAnswer.h"
#import "TGLocalization.h"
#import "TDError.h"
#import "TDLanguagePackInfo.h"
#import "TDLocalizationTargetInfo.h"
#import "TDMessage.h"
#import "TDMessageVideoNote.h"
#import "TDMessageVoiceNote.h"
#import "TDSpeechRecognitionResult.h"
#import "TDSpeechRecognitionResultError.h"
#import "TDSpeechRecognitionResultPending.h"
#import "TDSpeechRecognitionResultText.h"
#import "TDTextEntity.h"
#import "TDTextEntityType.h"
#import "TDVideoNote.h"
#import "TDVoiceNote.h"
#import "TDTextEntityTypeCustomEmoji.h"
#import "TDTextEntityTypeDateTime.h"
#import "TDTextEntityTypeMediaTimestamp.h"
#import "TDTextEntityTypeMentionName.h"
#import "TDTextEntityTypePreCode.h"
#import "TDTextEntityTypeTextUrl.h"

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

static NSDictionary *TGFlattenTranslationPack(TDLanguagePackInfo *pack) {
	if (!pack.identifier.length)
		return nil;
	NSString *name = pack.name;
	if (!name.length)
		name = pack.nativeName;
	if (!name.length)
		name = pack.identifier;
	NSString *nativeName = pack.nativeName;
	if (!nativeName.length)
		nativeName = name;
	return @{
		@"id" : pack.identifier,
		@"name" : name,
		@"nativeName" : nativeName,
		@"baseId" : pack.baseLanguagePackId,
		@"pluralCode" : pack.pluralCode,
		@"official" : @(pack.isOfficial),
		@"rtl" : @(pack.isRtl),
		@"beta" : @(pack.isBeta),
		@"installed" : @(pack.isInstalled),
		@"totalStrings" : @(pack.totalStringCount),
		@"translatedStrings" : @(pack.translatedStringCount),
		@"localStrings" : @(pack.localStringCount),
		@"translationUrl" : pack.translationUrl,
	};
}

NSArray *TGFlattenTranslationPacks(TDLocalizationTargetInfo *target) {
	NSMutableArray *out = [NSMutableArray arrayWithCapacity:target.languagePacks.count];
	for (TDLanguagePackInfo *item in target.languagePacks) {
		NSDictionary *pack = TGFlattenTranslationPack(item);
		if (pack)
			[out addObject:pack];
	}
	return out;
}

static TDSpeechRecognitionResult *TGFlattenTranslationRecognition(TDMessage *message) {
	if ([message.content isKindOfClass:TDMessageVoiceNote.class])
		return ((TDMessageVoiceNote *)message.content).voiceNote.speechRecognitionResult;
	if ([message.content isKindOfClass:TDMessageVideoNote.class])
		return ((TDMessageVideoNote *)message.content).videoNote.speechRecognitionResult;
	return nil;
}

NSDictionary *TGFlattenTranslationTranscript(TDMessage *message) {
	TDSpeechRecognitionResult *result = TGFlattenTranslationRecognition(message);
	switch (result.kind) {
		case TDSpeechRecognitionResultKindUnknown:
			return nil;
		case TDSpeechRecognitionResultKindSpeechRecognitionResultText:
			return @{@"state" : @"text",
				@"text" : ((TDSpeechRecognitionResultText *)result).text,
				@"error" : @""};
		case TDSpeechRecognitionResultKindSpeechRecognitionResultPending:
			return @{@"state" : @"pending",
				@"text" : ((TDSpeechRecognitionResultPending *)result).partialText,
				@"error" : @""};
		case TDSpeechRecognitionResultKindSpeechRecognitionResultError: {
			NSString *failure = ((TDSpeechRecognitionResultError *)result).error.message;
			return @{@"state" : @"error",
				@"text" : @"",
				@"error" : failure.length ? failure : TGL(@"Message.AudioTranscription.ErrorEmpty", @"No speech was recognised.")};
		}
	}
	return nil;
}

NSString *TGFlattenTranslationErrorMessage(TDError *error) {
	NSString *message = error.message;
	return message.length ? message : TGL(@"TDLib.RequestFailed", @"request failed");
}
