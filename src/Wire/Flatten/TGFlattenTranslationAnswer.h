#import <Foundation/Foundation.h>

@class TDError;
@class TDMessage;
@class TDSpeechRecognitionResult;
@class TDTextEntity;

NS_ASSUME_NONNULL_BEGIN

NSArray *TGFlattenTranslationEntities(NSArray<TDTextEntity *> * _Nullable entities);
TDSpeechRecognitionResult *_Nullable TGTranscriptOfMessage(TDMessage *_Nullable message);
NSString *TGTranscriptText(TDSpeechRecognitionResult *_Nullable result);
NSString *TGTranscriptErrorText(TDSpeechRecognitionResult *_Nullable result);
NSString *TGFlattenTranslationErrorMessage(TDError * _Nullable error);

NS_ASSUME_NONNULL_END
