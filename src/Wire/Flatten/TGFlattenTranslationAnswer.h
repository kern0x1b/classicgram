#import <Foundation/Foundation.h>

@class TDError;
@class TDMessage;
@class TDTextEntity;

NS_ASSUME_NONNULL_BEGIN

NSArray *TGFlattenTranslationEntities(NSArray<TDTextEntity *> * _Nullable entities);
NSDictionary * _Nullable TGFlattenTranslationTranscript(TDMessage * _Nullable message);
NSString *TGFlattenTranslationErrorMessage(TDError * _Nullable error);

NS_ASSUME_NONNULL_END
