#import "TGPrepaidGiveawayEditorController.h"

@class TDPrepaidGiveaway;

@interface TGPrepaidGiveawayEditorViewController : TGPrepaidGiveawayEditorController

@property (nonatomic, assign) int64_t chatId;
@property (nonatomic, strong) TDPrepaidGiveaway *giveaway;
@property (nonatomic, copy) void (^onLaunched)(long long giveawayId);

@end
