#import "TGClient+ChatState.h"
#import "TGMessageModel.h"
#import "TGClient+Private.h"
#import "TGClient+Translation.h"
#import "TGClient+TypedAnswer.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGFlattenTranslationAnswer.h"
#import "TGClient+TDSenders.h"
#import "TGLanguagePackDerivation.h"
#import "TDLib.h"

static NSString *TGTrString(id value) {
	return [value isKindOfClass:NSString.class] ? value : @"";
}

static NSDictionary *TGTrDict(id value) {
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

static NSArray<TDLanguagePackInfo *> *TGTrPacks(TDLocalizationTargetInfo *target) {
	NSMutableArray *packs = [NSMutableArray arrayWithCapacity:target.languagePacks.count];
	for (TDLanguagePackInfo *pack in target.languagePacks) {
		if (pack.identifier.length)
			[packs addObject:pack];
	}
	return packs;
}

@implementation TGClient (Translation)

#pragma mark - translating text

- (void)translateMessage:(int64_t)messageId
				  inChat:(int64_t)chatId
			  toLanguage:(NSString *)languageCode
					tone:(NSString *)tone
			  completion:(void (^)(NSString *, NSArray *, NSString *))completion {
	if (!languageCode.length) {
		if (completion)
			completion(nil, nil, TGStr_Login_UnknownError());
		return;
	}
	TDTranslateMessageText *request = [[TDTranslateMessageText alloc] initWithChatId:chatId
																		   messageId:messageId
																	  toLanguageCode:languageCode
																				tone:tone ?: @""];
	[self sendFunction:request completion:^(NSDictionary *result) {
		if (!completion)
			return;
		if (TGResultIsError(result)) {
			completion(nil, nil, TGResultErrorMessage(result));
			return;
		}
		NSString *text = TGTrString(result[@"text"]);
		NSArray *entities = TGTypedEntitiesFromWire(result[@"entities"]);
		completion(text.length ? text : nil, entities, @"");
	}];
}

- (void)translateText:(NSString *)text
			 entities:(NSArray<TDTextEntity *> *)entities
		   toLanguage:(NSString *)languageCode
				 tone:(NSString *)tone
		   completion:(void (^)(NSString *, NSArray *, NSString *))completion {
	if (!text.length) {
		if (completion)
			completion(nil, nil, nil);
		return;
	}

	if (!languageCode.length) {
		if (completion)
			completion(nil, nil, TGStr_Login_UnknownError());
		return;
	}

	TDFormattedText *formatted = [[TDFormattedText alloc] initWithText:text entities:entities ?: @[]];
	TDTranslateText *request = [[TDTranslateText alloc] initWithText:formatted
													  toLanguageCode:languageCode
																tone:tone ?: @""];
	[self sendFunction:request typedCompletion:^(TDFormattedText *answer, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(nil, nil, TGFlattenTranslationErrorMessage(error));
			return;
		}
		NSString *out = answer.text;
		NSArray *outEntities = answer.entities;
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
	return [self chatForId:chatId].isTranslatable;
}

#pragma mark - language packs

- (void)languagePacksWithCompletion:(void (^)(NSArray<TDLanguagePackInfo *> *, NSString *, BOOL))completion {
	if (!completion)
		return;

	__weak typeof(self) weakSelf = self;
	void (^answer)(NSArray *, BOOL) = ^(NSArray *packs, BOOL failed) {
		TDGetOption *request = [[TDGetOption alloc] initWithName:@"language_pack_id"];
		[weakSelf sendFunction:request
					completion:^(NSDictionary *option) {
						NSString *current = TGTrString(TGTrDict(option)[@"value"]);
						if (!current.length)
							current = [TGLocalization defaultLanguagePackId];
						completion(packs ?: [NSArray array], current, failed);
					}];
	};

	TDGetLocalizationTargetInfo *remoteRequest = [[TDGetLocalizationTargetInfo alloc] initWithOnlyLocal:NO];
	[self sendFunction:remoteRequest
		typedCompletion:^(TDLocalizationTargetInfo *target, TDError *error) {
			answer(TGTrPacks(target), error != nil);
		}];
}

- (void)synchronizeLanguagePack:(NSString *)packId {
	if (!packId.length)
		return;
	TDSynchronizeLanguagePack *request = [[TDSynchronizeLanguagePack alloc] initWithLanguagePackId:packId];
	[self sendFunction:request completion:nil];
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
				   completion:(void (^)(TDLanguagePackInfo *))completion {
	if (!packId.length) {
		if (completion)
			completion(nil);
		return;
	}

	TDGetLanguagePackInfo *request = [[TDGetLanguagePackInfo alloc] initWithLanguagePackId:packId];
	[self sendFunction:request
		typedCompletion:^(TDLanguagePackInfo *info, TDError *error) {
			if (!completion)
				return;
			completion(error || !info.identifier.length ? nil : info);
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
		[strongSelf languagePackInfoForId:packId completion:^(TDLanguagePackInfo *info) {
			TGClient *innerSelf = weakSelf;
			if (!innerSelf)
				return;
			NSString *pluralCode = info.pluralCode;
			if (!pluralCode.length) {
				NSLog(@"language pack %@ has no plural code", packId);
				if (completion)
					completion(NO, NO);
				return;
			}
			BOOL rtl = info.isRtl;
			[innerSelf setLanguage:packId];
			[innerSelf synchronizeLanguagePack:packId];
			[innerSelf tdGetLanguagePackStringsWithLanguagePackId:packId keys:@[] completion:^(TDLanguagePackStrings *result, TDError *error) {
				if (error != nil) {
					if (completion)
						completion(NO, NO);
					return;
				}
				[[TGLocalization shared] installPackId:packId strings:TGLanguagePackRuntimeStrings(result) pluralCode:pluralCode rtl:rtl];
				if (completion)
					completion(YES, NO);
			}];
		}];
	}];
}

#pragma mark - speech recognition

- (void)speechTranscriptForMessage:(int64_t)messageId
							inChat:(int64_t)chatId
						completion:(void (^)(TDSpeechRecognitionResult *))completion {
	TDGetMessage *request = [[TDGetMessage alloc] initWithChatId:chatId messageId:messageId];
	[self sendFunction:request
		typedCompletion:^(TDMessage *message, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil);
				return;
			}
			completion(TGTranscriptOfMessage(message));
		}];
}

@end
