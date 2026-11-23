#import <Foundation/Foundation.h>
#import "TGChatEventsSpamBridge.h"

@class NSDictionary;

@protocol TGChatEventsSpamListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(NSDictionary *)model;
- (BOOL)isSelectedModel:(NSDictionary *)model;
- (BOOL)canReport;
- (void)reportPressed;

@end

@interface TGChatEventsSpamListItem : NSObject <TGChatEventsSpamItem>

@property (nonatomic, assign) BOOL selected;
@property (nonatomic, assign) BOOL plain;
@property (nonatomic, assign) BOOL reportable;
@property (nonatomic, assign) NSInteger rowId;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) NSDictionary *model;

@end

@interface TGChatEventsSpamListBridge : NSObject <TGChatEventsSpamBridge>

@property (nonatomic, weak) id<TGChatEventsSpamListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
