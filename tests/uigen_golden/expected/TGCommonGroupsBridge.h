#import <Foundation/Foundation.h>
#import "TGCommonGroupsContent.h"

@protocol TGCommonGroupsItem <NSObject>

@property (nonatomic, readonly, assign) long long chatId;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGCommonGroupsBridge <NSObject>

- (TGCommonGroupsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (BOOL)loadFailedNotice;
- (void)selectItem:(id<TGCommonGroupsItem>)item;

@end
