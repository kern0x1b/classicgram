#import <Foundation/Foundation.h>

@interface TGPublicChatRowModel : NSObject

@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, copy) NSDictionary *chat;
@property (nonatomic, readonly, assign) int64_t chatId;

+ (instancetype)modelWithChat:(NSDictionary *)chat;

@end
