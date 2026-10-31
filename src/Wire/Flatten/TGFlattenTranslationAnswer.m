#import "TGFlattenTranslationAnswer.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDLib.h"
#import "TGDecodeFault.h"

TDSpeechRecognitionResult *TGTranscriptOfMessage(TDMessage *message) {
	TDSpeechRecognitionResult *result = nil;
	if ([message.content isKindOfClass:TDMessageVoiceNote.class])
		result = ((TDMessageVoiceNote *)message.content).voiceNote.speechRecognitionResult;
	else if ([message.content isKindOfClass:TDMessageVideoNote.class])
		result = ((TDMessageVideoNote *)message.content).videoNote.speechRecognitionResult;
	if (!result)
		return nil;
	switch (result.kind) {
		case TDSpeechRecognitionResultKindSpeechRecognitionResultText:
		case TDSpeechRecognitionResultKindSpeechRecognitionResultPending:
		case TDSpeechRecognitionResultKindSpeechRecognitionResultError:
			return result;
		case TDSpeechRecognitionResultKindUnknown:
			[TGDecodeFault reportTypeName:@"TDSpeechRecognitionResult" source:TGDecodeSourceLocal reason:@"speech recognition result has no known kind"];
			return nil;
	}
}

NSString *TGTranscriptText(TDSpeechRecognitionResult *result) {
	if (!result)
		return @"";
	switch (result.kind) {
		case TDSpeechRecognitionResultKindSpeechRecognitionResultText:
			return ((TDSpeechRecognitionResultText *)result).text ?: @"";
		case TDSpeechRecognitionResultKindSpeechRecognitionResultPending:
			return ((TDSpeechRecognitionResultPending *)result).partialText ?: @"";
		case TDSpeechRecognitionResultKindSpeechRecognitionResultError:
			return @"";
		case TDSpeechRecognitionResultKindUnknown:
			[TGDecodeFault reportTypeName:@"TDSpeechRecognitionResult" source:TGDecodeSourceLocal reason:@"speech recognition result has no known kind"];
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
