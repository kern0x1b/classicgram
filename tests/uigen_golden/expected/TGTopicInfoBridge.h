#import <Foundation/Foundation.h>
#import "TGTopicInfoContent.h"

@protocol TGTopicInfoItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, assign) BOOL isEmpty;
@property (nonatomic, readonly, assign) BOOL isRecent;
@property (nonatomic, readonly, assign) long long rowId;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGTopicInfoBridge <NSObject>

- (TGTopicInfoContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (BOOL)canPinMessages;
- (void)unpinAll;

@end
