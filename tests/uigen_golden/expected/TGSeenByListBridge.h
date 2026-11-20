#import <Foundation/Foundation.h>
#import "TGSeenByBridge.h"

@class NSDictionary;

@protocol TGSeenByListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (NSString *)statusText;

@end

@interface TGSeenByListItem : NSObject <TGSeenByItem>

@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) long long userId;
@property (nonatomic, strong) NSDictionary *model;

@end

@interface TGSeenByListBridge : NSObject <TGSeenByBridge>

@property (nonatomic, weak) id<TGSeenByListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
