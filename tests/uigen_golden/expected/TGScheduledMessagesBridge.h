#import <Foundation/Foundation.h>
#import "TGScheduledMessagesContent.h"

@protocol TGScheduledMessagesItem <NSObject>

@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGScheduledMessagesBridge <NSObject>

- (TGScheduledMessagesContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)footerText;
- (void)selectItem:(id<TGScheduledMessagesItem>)item;

@end
