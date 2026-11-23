#import <Foundation/Foundation.h>
#import "TGSavedMessagesTagFilterContent.h"

@protocol TGSavedMessagesTagFilterItem <NSObject>

@property (nonatomic, readonly, assign) long long position;
@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGSavedMessagesTagFilterBridge <NSObject>

- (TGSavedMessagesTagFilterContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)screenTitle;
- (BOOL)canLoadMore;
- (void)loadMoreMessages;
- (void)selectItem:(id<TGSavedMessagesTagFilterItem>)item;

@end
