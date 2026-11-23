#import <Foundation/Foundation.h>
#import "TGPrepaidGiveawaysContent.h"

@protocol TGPrepaidGiveawaysItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, assign) long long giveawayId;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGPrepaidGiveawaysBridge <NSObject>

- (TGPrepaidGiveawaysContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)selectItem:(id<TGPrepaidGiveawaysItem>)item;

@end
