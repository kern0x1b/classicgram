#import "TGPrepaidGiveawaysScreenController.h"

@class TDPrepaidGiveaway;

@interface TGPrepaidGiveawayViewController : TGPrepaidGiveawaysScreenController

- (instancetype)initWithChatId:(int64_t)chatId giveaways:(NSArray<TDPrepaidGiveaway *> *)giveaways;

@end
