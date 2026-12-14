#import <Foundation/Foundation.h>

@class TDError;
@class UIView;

@interface TGFolderSupport : NSObject

+ (NSString *)glyphForIconName:(NSString *)name;
+ (void)offerToLeaveChatsForFolder:(NSInteger)identifier inView:(UIView *)view completion:(void (^)(NSArray *leaveChatIds, TDError *error))completion;
+ (void)showFolderLimitAlertForLimit:(NSInteger)limit;
+ (void)showFolderErrorAlert:(TDError *)error;

@end
