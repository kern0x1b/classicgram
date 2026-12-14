#import <UIKit/UIKit.h>

@class TDError;

@interface TGFolderSupport : NSObject

+ (NSString *)glyphForIconName:(NSString *)name;
+ (void)offerToLeaveChatsForFolder:(NSInteger)identifier fromRect:(CGRect)rect inView:(UIView *)view completion:(void (^)(NSArray *leaveChatIds, TDError *error))completion;
+ (void)showFolderLimitAlertForLimit:(NSInteger)limit;
+ (void)showFolderError:(TDError *)error title:(NSString *)title;

@end
