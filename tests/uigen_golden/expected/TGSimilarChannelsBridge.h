#import <Foundation/Foundation.h>
#import "TGSimilarChannelsContent.h"

@protocol TGSimilarChannelsItem <NSObject>

@property (nonatomic, readonly, assign) long long chatId;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGSimilarChannelsBridge <NSObject>

- (TGSimilarChannelsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)titleText;

@end
