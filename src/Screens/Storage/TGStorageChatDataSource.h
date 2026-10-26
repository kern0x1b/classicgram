#import <Foundation/Foundation.h>
#import "TGStorageChatScreen.h"

@class TGTableScreenController;

@interface TGStorageChatDataSource : NSObject <TGStorageChatScreenSource>

@property (nonatomic, weak) TGTableScreenController *controller;
@property (nonatomic, assign) int64_t chatId;
@property (nonatomic, copy) NSString *chatTitle;
@property (nonatomic, assign) long long bytes;
@property (nonatomic, assign) NSInteger files;
@property (nonatomic, copy) void (^didChange)(void);

- (void)reload;

@end
