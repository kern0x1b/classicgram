#import <Foundation/Foundation.h>

@interface TGPreferenceFaultNotice : NSObject

+ (void)setPresenter:(BOOL (^)(NSString *text))presenter;
+ (void)reportResetOfSetting:(NSString *)title;
+ (void)presentPending;

@end
