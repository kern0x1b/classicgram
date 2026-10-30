#import <Foundation/Foundation.h>

@interface TGPreferenceFaultNotice : NSObject

+ (void)setPresenter:(void (^)(NSString *text))presenter;
+ (void)reportResetOfSetting:(NSString *)title;

@end
