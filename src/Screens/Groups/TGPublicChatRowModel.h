#import <Foundation/Foundation.h>

@class TGPublicChatEntry;

@interface TGPublicChatRowModel : NSObject

@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) int64_t chatId;

+ (instancetype)modelWithChat:(TGPublicChatEntry *)chat;

@end
