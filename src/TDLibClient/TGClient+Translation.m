#import "TGClient+ChatState.h"
#import "TGClient+Private.h"
#import "TGClient+Translation.h"
#import "TGClient+TypedAnswer.h"
#import "TGLocalization.h"
#import "TGFlattenTranslation.h"
#import "TGFlattenTranslationAnswer.h"
#import "TGFlattenMessage.h"
#import "TDAddCustomServerLanguagePack.h"
#import "TDDeleteLanguagePack.h"
#import "TDError.h"
#import "TDFormattedText.h"
#import "TDGetLanguagePackInfo.h"
#import "TDGetLanguagePackStrings.h"
#import "TDGetLocalizationTargetInfo.h"
#import "TDGetMessage.h"
#import "TDGetOption.h"
#import "TDLocalizationTargetInfo.h"
#import "TDMessage.h"
#import "TDRateSpeechRecognition.h"
#import "TDSynchronizeLanguagePack.h"
#import "TDTextEntity.h"
#import "TDToggleChatIsTranslatable.h"
#import "TDTranslateMessageText.h"
#import "TDTranslateText.h"

static NSString *TGTrString(id value) {
	return [value isKindOfClass:NSString.class] ? value : @"";
}

static NSArray *TGTrArray(id value) {
	return [value isKindOfClass:NSArray.class] ? value : nil;
}

static NSDictionary *TGTrDict(id value) {
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

static NSArray *TGTrTypedEntities(NSArray *entities) {
	NSMutableArray *typed = [NSMutableArray arrayWithCapacity:entities.count];
	for (id entity in entities) {
		TDTextEntity *value = [TDTextEntity objectWithJSON:entity];
		if (value)
			[typed addObject:value];
	}
	return typed;
}

@implementation TGClient (Translation)

#pragma mark - translating text

- (void)translateMessage:(int64_t)messageId
				  inChat:(int64_t)chatId
			  toLanguage:(NSString *)languageCode
					tone:(NSString *)tone
			  completion:(void (^)(NSString *, NSArray *, NSString *))completion {
	TDTranslateMessageText *request = [[TDTranslateMessageText alloc] initWithChatId:chatId
		messageId:messageId
		toLanguageCode:languageCode.length ? languageCode : @"en"
		tone:tone ?: @""];
	[self sendFunction:request completion:^(NSDictionary *result) {
		if (!completion)
			return;
		if (TGResultIsError(result)) {
			completion(nil, nil, TGResultErrorMessage(result));
			return;
		}
		NSString *text = TGTrString(result[@"text"]);
		NSArray *entities = TGFlattenEntities(result[@"entities"]);
		completion(text.length ? text : nil, entities, @"");
	}];
}

- (void)translateText:(NSString *)text
			 entities:(NSArray *)entities
		   toLanguage:(NSString *)languageCode
				 tone:(NSString *)tone
		   completion:(void (^)(NSString *, NSArray *, NSString *))completion {
	if (!text.length) {
		if (completion)
			completion(nil, nil, nil);
		return;
	}

	TDFormattedText *formatted = [[TDFormattedText alloc] initWithText:text entities:TGTrTypedEntities(entities)];
	TDTranslateText *request = [[TDTranslateText alloc] initWithText:formatted
		toLanguageCode:languageCode.length ? languageCode : @"en"
		tone:tone ?: @""];
	[self sendFunction:request typedCompletion:^(TDFormattedText *answer, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(nil, nil, TGFlattenTranslationErrorMessage(error));
			return;
		}
		NSString *out = answer.text;
		NSArray *outEntities = TGFlattenTranslationEntities(answer.entities);
		completion(out.length ? out : nil, outEntities, @"");
	}];
}

- (void)setChat:(int64_t)chatId
	translatable:(BOOL)translatable
	  completion:(void (^)(BOOL ok))completion {
	TDToggleChatIsTranslatable *request = [[TDToggleChatIsTranslatable alloc] initWithChatId:chatId isTranslatable:translatable];
	[self sendFunction:request completion:^(NSDictionary *result) {
		if (completion)
			completion(!TGResultIsError(result));
	}];
}

- (BOOL)isChatTranslatable:(int64_t)chatId {
	return [self.chatsById[@(chatId)][@"isTranslatable"] boolValue];
}

#pragma mark - language packs

- (void)languagePacksWithCompletion:(void (^)(NSArray *, NSString *, BOOL))completion {
	if (!completion)
		return;

	__weak typeof(self) weakSelf = self;
	void (^answer)(NSArray *, BOOL) = ^(NSArray *packs, BOOL failed) {
		TDGetOption *request = [[TDGetOption alloc] initWithName:@"language_pack_id"];
		[weakSelf sendFunction:request
			   completion:^(NSDictionary *option) {
				   NSString *current = TGTrString(TGTrDict(option)[@"value"]);
				   if (!current.length)
					   current = @"en";
				   completion(packs ?: [NSArray array], current, failed);
			   }];
	};

	TDGetLocalizationTargetInfo *remoteRequest = [[TDGetLocalizationTargetInfo alloc] initWithOnlyLocal:NO];
	[self sendFunction:remoteRequest
		typedCompletion:^(TDLocalizationTargetInfo *target, TDError *error) {
			NSArray *packs = TGFlattenTranslationPacks(target);
			if (packs.count) {
				answer(packs, NO);
				return;
			}
			BOOL remoteFailed = error != nil;
			TDGetLocalizationTargetInfo *localRequest = [[TDGetLocalizationTargetInfo alloc] initWithOnlyLocal:YES];
			[weakSelf sendFunction:localRequest
				typedCompletion:^(TDLocalizationTargetInfo *local, TDError *localError) {
					NSArray *localPacks = TGFlattenTranslationPacks(local);
					answer(localPacks, localPacks.count ? NO : remoteFailed || localError != nil);
				}];
		}];
}

- (void)synchronizeLanguagePack:(NSString *)packId {
	if (!packId.length)
		return;
	TDSynchronizeLanguagePack *request = [[TDSynchronizeLanguagePack alloc] initWithLanguagePackId:packId];
	[self sendFunction:request completion:nil];
}

- (void)languagePackStrings:(NSString *)packId
					   keys:(NSArray *)keys
				 completion:(void (^)(NSDictionary *))completion {
	if (!completion)
		return;
	if (!packId.length) {
		completion([NSDictionary dictionary]);
		return;
	}

	NSMutableArray *wanted = [NSMutableArray array];
	for (id key in keys) {
		if ([key isKindOfClass:NSString.class])
			[wanted addObject:key];
	}

	TDGetLanguagePackStrings *request = [[TDGetLanguagePackStrings alloc] initWithLanguagePackId:packId keys:wanted];
	[self sendFunction:request
		completion:^(NSDictionary *result) {
			if (TGResultIsError(result)) {
				completion(nil);
				return;
			}
			NSMutableDictionary *out = [NSMutableDictionary dictionary];
			for (id item in TGTrArray(TGTrDict(result)[@"strings"])) {
				NSDictionary *entry = TGTrDict(item);
				NSString *key = TGTrString(entry[@"key"]);
				id value = TGTrStringValue(entry[@"value"]);
				if (key.length && value)
					[out setObject:value forKey:key];
			}
			completion(out);
		}];
}

- (void)deleteLanguagePack:(NSString *)packId
				completion:(void (^)(BOOL))completion {
	if (!packId.length) {
		if (completion)
			completion(NO);
		return;
	}

	TDDeleteLanguagePack *request = [[TDDeleteLanguagePack alloc] initWithLanguagePackId:packId];
	[self sendFunction:request
		completion:^(NSDictionary *result) {
			if (completion)
				completion(!TGResultIsError(result));
		}];
}

- (void)languagePackInfoForId:(NSString *)packId
				   completion:(void (^)(NSDictionary *))completion {
	if (!packId.length) {
		if (completion)
			completion(nil);
		return;
	}

	TDGetLanguagePackInfo *request = [[TDGetLanguagePackInfo alloc] initWithLanguagePackId:packId];
	[self sendFunction:request
		completion:^(NSDictionary *result) {
			if (!completion)
				return;
			completion(TGResultIsError(result) ? nil : TGTrPack(result));
		}];
}

- (void)addCustomServerLanguagePack:(NSString *)packId
						 completion:(void (^)(BOOL))completion {
	if (!packId.length) {
		if (completion)
			completion(NO);
		return;
	}

	TDAddCustomServerLanguagePack *request = [[TDAddCustomServerLanguagePack alloc] initWithLanguagePackId:packId];
	[self sendFunction:request
		completion:^(NSDictionary *result) {
			if (completion)
				completion(!TGResultIsError(result));
		}];
}

- (void)applyLanguagePack:(NSString *)packId
				completion:(void (^)(BOOL success, BOOL packNotFound))completion {
	if (!packId.length) {
		if (completion)
			completion(NO, YES);
		return;
	}

	__weak typeof(self) weakSelf = self;
	[self addCustomServerLanguagePack:packId completion:^(BOOL ok) {
		TGClient *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!ok) {
			if (completion)
				completion(NO, YES);
			return;
		}
		[strongSelf setLanguage:packId];
		[strongSelf synchronizeLanguagePack:packId];
		[strongSelf languagePackInfoForId:packId completion:^(NSDictionary *info) {
			TGClient *innerSelf = weakSelf;
			if (!innerSelf)
				return;
			NSString *pluralCode = [info[@"pluralCode"] isKindOfClass:[NSString class]] ? info[@"pluralCode"] : packId;
			BOOL rtl = [info[@"rtl"] boolValue];
			[innerSelf languagePackStrings:packId keys:nil completion:^(NSDictionary *strings) {
				if (!strings) {
					if (completion)
						completion(NO, NO);
					return;
				}
				[[TGLocalization shared] installPackId:packId strings:strings pluralCode:pluralCode rtl:rtl];
				if (completion)
					completion(YES, NO);
			}];
		}];
	}];
}

#pragma mark - speech recognition

- (void)speechTranscriptForMessage:(int64_t)messageId
							inChat:(int64_t)chatId
						completion:(void (^)(NSDictionary *))completion {
	TDGetMessage *request = [[TDGetMessage alloc] initWithChatId:chatId messageId:messageId];
	[self sendFunction:request
		typedCompletion:^(TDMessage *message, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil);
				return;
			}
			completion(TGFlattenTranslationTranscript(message));
		}];
}

- (void)rateSpeechRecognitionForMessage:(int64_t)messageId
								 inChat:(int64_t)chatId
								   good:(BOOL)good {
	TDRateSpeechRecognition *request = [[TDRateSpeechRecognition alloc] initWithChatId:chatId messageId:messageId isGood:good];
	[self sendFunction:request completion:nil];
}

@end
