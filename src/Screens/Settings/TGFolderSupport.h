#import <Foundation/Foundation.h>

@interface TGFolderSupport : NSObject

+ (NSString *)glyphForIconName:(NSString *)name;
+ (void)offerToLeaveChatsForFolder:(NSInteger)identifier completion:(void (^)(NSArray *leaveChatIds))completion;
+ (void)showFolderLimitAlertForLimit:(NSInteger)limit;

@end
