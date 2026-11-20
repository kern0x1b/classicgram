#import <Foundation/Foundation.h>
#import "TGCommonGroupsBridge.h"

@class NSDictionary;

@protocol TGCommonGroupsListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(NSDictionary *)model;
- (BOOL)loadFailedNotice;

@end

@interface TGCommonGroupsListItem : NSObject <TGCommonGroupsItem>

@property (nonatomic, assign) long long chatId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) NSDictionary *model;

@end

@interface TGCommonGroupsListBridge : NSObject <TGCommonGroupsBridge>

@property (nonatomic, weak) id<TGCommonGroupsListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
