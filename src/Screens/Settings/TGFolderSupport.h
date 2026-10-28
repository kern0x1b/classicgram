#import <Foundation/Foundation.h>

@class TDError;

@interface TGFolderSupport : NSObject

+ (NSString *)glyphForIconName:(NSString *)name;
+ (void)offerToLeaveChatsForFolder:(NSInteger)identifier completion:(void (^)(NSArray *leaveChatIds, TDError *error))completion;
+ (void)showFolderLimitAlertForLimit:(NSInteger)limit;
+ (void)showFolderErrorAlert:(TDError *)error;

@end
