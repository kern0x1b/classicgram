#import "TGFlattenTranslation.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGFlattenValues.h"
#import "TDLib.h"

static NSString *TGTrString(id value) {
	return [value isKindOfClass:NSString.class] ? value : @"";
}

static NSDictionary *TGTrDict(id value) {
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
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
			@"error" : TGFlattenLength(message) ? message : TGStr_Message_AudioTranscription_ErrorEmpty()};
	}
	return nil;
}
