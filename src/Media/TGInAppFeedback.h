#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface TGInAppFeedback : NSObject

+ (void)previewToneId:(long long)toneId;
+ (void)vibrate;

@end

NS_ASSUME_NONNULL_END
