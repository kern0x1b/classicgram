#import <Foundation/Foundation.h>
#import "TGTopicInfoBridge.h"

@class NSDictionary;

@protocol TGTopicInfoListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (BOOL)canPinMessages;
- (void)unpinAll;

@end

@interface TGTopicInfoListItem : NSObject <TGTopicInfoItem>

@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) BOOL isEmpty;
@property (nonatomic, assign) BOOL isRecent;
@property (nonatomic, assign) long long rowId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGTopicInfoListBridge : NSObject <TGTopicInfoBridge>

@property (nonatomic, weak) id<TGTopicInfoListHandler> handler;
@property (nonatomic, copy) NSArray *detailRowsModels;
@property (nonatomic, copy) NSArray *recentRowsModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
