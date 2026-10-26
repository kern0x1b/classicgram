#import <Foundation/Foundation.h>

@class TDError;

NS_ASSUME_NONNULL_BEGIN

typedef void (^TDAnswerCompletion)(id _Nullable result, TDError * _Nullable error);

#ifdef __cplusplus
extern "C" {
#endif

id _Nullable TDDecodeAnswer(NSDictionary * _Nullable json, Class resultClass, TDError * _Nullable * _Nonnull error);
void TDDeliverAnswer(NSDictionary * _Nullable json, Class resultClass, TDAnswerCompletion completion);

#ifdef __cplusplus
}
#endif

NS_ASSUME_NONNULL_END
