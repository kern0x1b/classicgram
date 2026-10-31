#import "TGFlattenTranslationAnswer.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDLib.h"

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
		case TDSpeechRecognitionResultKindUnknown:
			return nil;
	}
}

NSString *TGTranscriptText(TDSpeechRecognitionResult *result) {
	switch (result.kind) {
		case TDSpeechRecognitionResultKindSpeechRecognitionResultText:
			return ((TDSpeechRecognitionResultText *)result).text ?: @"";
		case TDSpeechRecognitionResultKindSpeechRecognitionResultPending:
			return ((TDSpeechRecognitionResultPending *)result).partialText ?: @"";
		case TDSpeechRecognitionResultKindUnknown:
		case TDSpeechRecognitionResultKindSpeechRecognitionResultError:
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
