#import <Foundation/Foundation.h>

@class TDError;
@class TDLocalizationTargetInfo;
@class TDMessage;
@class TDTextEntity;

NS_ASSUME_NONNULL_BEGIN

NSArray *TGFlattenTranslationEntities(NSArray<TDTextEntity *> * _Nullable entities);
NSArray *TGFlattenTranslationPacks(TDLocalizationTargetInfo * _Nullable target);
NSDictionary * _Nullable TGFlattenTranslationTranscript(TDMessage * _Nullable message);
NSString *TGFlattenTranslationErrorMessage(TDError * _Nullable error);

NS_ASSUME_NONNULL_END
