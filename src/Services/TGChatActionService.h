#import <Foundation/Foundation.h>

@class TDUpdateChatAction;

@interface TGChatActionService : NSObject

+ (NSString *)chatActionPhraseForChatId:(int64_t)chatId;

@end
