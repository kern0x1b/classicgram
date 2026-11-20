#import <Foundation/Foundation.h>
#import "TGSavedMessagesTagFilterBridge.h"

@class TDMessage;

@protocol TGSavedMessagesTagFilterListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(TDMessage *)model;
- (NSString *)screenTitle;
- (BOOL)canLoadMore;
- (void)loadMoreMessages;

@end

@interface TGSavedMessagesTagFilterListItem : NSObject <TGSavedMessagesTagFilterItem>

@property (nonatomic, assign) long long position;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) TDMessage *model;

@end

@interface TGSavedMessagesTagFilterListBridge : NSObject <TGSavedMessagesTagFilterBridge>

@property (nonatomic, weak) id<TGSavedMessagesTagFilterListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
