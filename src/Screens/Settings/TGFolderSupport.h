#import <Foundation/Foundation.h>

@class TDError;
@class UIView;

@interface TGFolderSupport : NSObject

+ (NSString *)glyphForIconName:(NSString *)name;
+ (void)offerToLeaveChatsForFolder:(NSInteger)identifier completion:(void (^)(NSArray *leaveChatIds, TDError *error))completion;
+ (void)showFolderLimitAlertForLimit:(NSInteger)limit;
+ (void)showFolderError:(TDError *)error inView:(UIView *)host;

@end
