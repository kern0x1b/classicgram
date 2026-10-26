#import "TGFlattenTranslation.h"
#import "TGLocalization.h"
#import "TGFlattenValues.h"
#import "TDLanguagePackStringValue.h"
#import "TDSpeechRecognitionResult.h"

static NSString *TGTrString(id value) {
	return [value isKindOfClass:NSString.class] ? value : @"";
}

static NSNumber *TGTrNumber(id value) {
	return [value isKindOfClass:NSNumber.class] ? value : @(0);
}

static NSArray *TGTrArray(id value) {
	return [value isKindOfClass:NSArray.class] ? value : nil;
}

static NSDictionary *TGTrDict(id value) {
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

NSDictionary *TGTrFormattedText(NSString *text, NSArray *entities) {
	return @{@"@type" : @"formattedText",
		@"text" : text ?: @"",
		@"entities" : entities ?: @[]};
}

NSDictionary *TGTrPack(id raw) {
	NSDictionary *p = TGTrDict(raw);
	if (!TGFlattenLength(TGTrString(TGFlattenDictOf(p)[@"id"])))
		return nil;
	NSString *name = TGTrString(TGFlattenDictOf(p)[@"name"]);
	if (!TGFlattenLength(name))
		name = TGTrString(TGFlattenDictOf(p)[@"native_name"]);
	if (!TGFlattenLength(name))
		name = TGTrString(TGFlattenDictOf(p)[@"id"]);
	NSString *nativeName = TGTrString(TGFlattenDictOf(p)[@"native_name"]);
	if (!TGFlattenLength(nativeName))
		nativeName = name;
	return @{
		@"id" : TGTrString(TGFlattenDictOf(p)[@"id"]),
		@"name" : name,
		@"nativeName" : nativeName,
		@"baseId" : TGTrString(TGFlattenDictOf(p)[@"base_language_pack_id"]),
		@"pluralCode" : TGTrString(TGFlattenDictOf(p)[@"plural_code"]),
		@"official" : @(TGFlattenBool(TGFlattenDictOf(p)[@"is_official"])),
		@"rtl" : @(TGFlattenBool(TGFlattenDictOf(p)[@"is_rtl"])),
		@"beta" : @(TGFlattenBool(TGFlattenDictOf(p)[@"is_beta"])),
		@"installed" : @(TGFlattenBool(TGFlattenDictOf(p)[@"is_installed"])),
		@"totalStrings" : TGTrNumber(TGFlattenDictOf(p)[@"total_string_count"]),
		@"translatedStrings" : TGTrNumber(TGFlattenDictOf(p)[@"translated_string_count"]),
		@"localStrings" : TGTrNumber(TGFlattenDictOf(p)[@"local_string_count"]),
		@"translationUrl" : TGTrString(TGFlattenDictOf(p)[@"translation_url"]),
	};
}

NSArray *TGTrPacks(NSDictionary *target) {
	NSArray *raw = TGTrArray(TGFlattenDictOf(TGTrDict(target))[@"language_packs"]);
	NSMutableArray *out = [NSMutableArray array];
	for (id item in TGFlattenCollectionOf(raw)) {
		NSDictionary *pack = TGTrPack(item);
		if (pack)
			[out addObject:pack];
	}
	return out;
}

NSDictionary *TGTrTranscript(id raw) {
	NSDictionary *r = TGTrDict(raw);
	NSString *type = TGTrString(TGFlattenDictOf(r)[@"@type"]);
	if (TDSpeechRecognitionResultKindForTypeName(type) == TDSpeechRecognitionResultKindSpeechRecognitionResultText)
		return @{@"state" : @"text",
			@"text" : TGTrString(TGFlattenDictOf(r)[@"text"]),
			@"error" : @""};
	if (TDSpeechRecognitionResultKindForTypeName(type) == TDSpeechRecognitionResultKindSpeechRecognitionResultPending)
		return @{@"state" : @"pending",
			@"text" : TGTrString(TGFlattenDictOf(r)[@"partial_text"]),
			@"error" : @""};
	if (TDSpeechRecognitionResultKindForTypeName(type) == TDSpeechRecognitionResultKindSpeechRecognitionResultError) {
		NSString *message = TGTrString(TGFlattenDictOf(TGTrDict(TGFlattenDictOf(r)[@"error"]))[@"message"]);
		return @{@"state" : @"error",
			@"text" : @"",
			@"error" : TGFlattenLength(message) ? message : TGL(@"Message.AudioTranscription.ErrorEmpty", @"No speech was recognised.")};
	}
	return nil;
}

NSDictionary *TGTrNoteOfMessage(NSDictionary *message) {
	NSDictionary *content = TGTrDict(TGFlattenDictOf(TGTrDict(message))[@"content"]);
	NSDictionary *note = TGTrDict(TGFlattenDictOf(content)[@"voice_note"]);
	if (!note)
		note = TGTrDict(TGFlattenDictOf(content)[@"video_note"]);
	return note;
}

id TGTrStringValue(id raw) {
	NSDictionary *v = TGTrDict(raw);
	NSString *type = TGTrString(TGFlattenDictOf(v)[@"@type"]);
	if (TDLanguagePackStringValueKindForTypeName(type) == TDLanguagePackStringValueKindLanguagePackStringValueOrdinary)
		return TGTrString(TGFlattenDictOf(v)[@"value"]);
	if (TDLanguagePackStringValueKindForTypeName(type) != TDLanguagePackStringValueKindLanguagePackStringValuePluralized)
		return nil;

	NSArray *forms = @[ @"zero", @"one", @"two", @"few", @"many", @"other" ];
	NSMutableDictionary *plural = [NSMutableDictionary dictionary];
	for (NSString *form in TGFlattenCollectionOf(forms)) {
		NSString *value = TGTrString(v[[form stringByAppendingString:@"_value"]]);
		if (TGFlattenLength(value))
			[plural setObject:value forKey:form];
	}
	return [TGFlattenCollectionOf(plural) count] ? plural : nil;
}
