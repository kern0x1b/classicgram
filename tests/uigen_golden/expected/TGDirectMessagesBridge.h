#import <Foundation/Foundation.h>
#import "TGDirectMessagesContent.h"

@protocol TGDirectMessagesItem <NSObject>

@property (nonatomic, readonly, assign) long long position;
@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGDirectMessagesBridge <NSObject>

- (TGDirectMessagesContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)screenTitle;
- (void)selectItem:(id<TGDirectMessagesItem>)item;
- (void)accessoryItem:(id<TGDirectMessagesItem>)item atIndexPath:(NSIndexPath *)indexPath;

@end
