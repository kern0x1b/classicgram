#import <Foundation/Foundation.h>
#import "TGProfileBoostsBridge.h"

@class NSDictionary;

@protocol TGProfileBoostsListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (void)selectActionRowsModel:(NSDictionary *)model;
- (void)selectBoosterRowsModel:(NSDictionary *)model;
- (NSString *)summaryFooter;
- (BOOL)hasStatus;
- (BOOL)hasBoosters;
- (BOOL)hasFeatureRows;
- (BOOL)canLoadMoreBoosters;
- (void)loadMoreBoosters;

@end

@interface TGProfileBoostsListItem : NSObject <TGProfileBoostsItem>

@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) BOOL hasAction;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, assign) BOOL isPlain;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGProfileBoostsListBridge : NSObject <TGProfileBoostsBridge>

@property (nonatomic, weak) id<TGProfileBoostsListHandler> handler;
@property (nonatomic, copy) NSArray *actionRowsModels;
@property (nonatomic, copy) NSArray *boosterRowsModels;
@property (nonatomic, copy) NSArray *featureRowsModels;
@property (nonatomic, copy) NSArray *summaryRowsModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
