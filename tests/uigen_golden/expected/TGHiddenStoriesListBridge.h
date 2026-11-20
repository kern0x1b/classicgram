#import <Foundation/Foundation.h>
#import "TGHiddenStoriesBridge.h"

@class NSDictionary;

@protocol TGHiddenStoriesListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)unhidePosterAt:(NSInteger)value;

@end

@interface TGHiddenStoriesListItem : NSObject <TGHiddenStoriesItem>

@property (nonatomic, assign) long long posterId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) NSDictionary *model;

@end

@interface TGHiddenStoriesListBridge : NSObject <TGHiddenStoriesBridge>

@property (nonatomic, weak) id<TGHiddenStoriesListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
