#import <Foundation/Foundation.h>
#import "TGOldChannelsContent.h"

@protocol TGOldChannelsItem <NSObject>

@property (nonatomic, readonly, assign) long long chatId;
@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL selected;

@end

@protocol TGOldChannelsBridge <NSObject>

- (TGOldChannelsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)selectItem:(id<TGOldChannelsItem>)item;

@end
