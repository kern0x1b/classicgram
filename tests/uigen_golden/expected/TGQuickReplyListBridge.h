#import <Foundation/Foundation.h>
#import "TGQuickReplyListContent.h"

@protocol TGQuickReplyListItem <NSObject>

@property (nonatomic, readonly, assign) long long position;
@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGQuickReplyListBridge <NSObject>

- (TGQuickReplyListContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)deleteShortcutAt:(NSInteger)value;
- (void)moveFrom:(NSInteger)from to:(NSInteger)to;
- (void)selectItem:(id<TGQuickReplyListItem>)item;
- (void)accessoryItem:(id<TGQuickReplyListItem>)item atIndexPath:(NSIndexPath *)indexPath;

@end
