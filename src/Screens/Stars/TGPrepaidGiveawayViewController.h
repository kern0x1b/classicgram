#import "TGPrepaidGiveawaysController.h"

@class TDPrepaidGiveaway;

@interface TGPrepaidGiveawayViewController : TGPrepaidGiveawaysController

- (instancetype)initWithChatId:(int64_t)chatId giveaways:(NSArray<TDPrepaidGiveaway *> *)giveaways;

@end
