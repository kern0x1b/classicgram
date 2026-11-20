#import <Foundation/Foundation.h>
#import "TGProfileBoostsContent.h"

@protocol TGProfileBoostsItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, assign) BOOL hasAction;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, assign) BOOL isPlain;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGProfileBoostsBridge <NSObject>

- (TGProfileBoostsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)summaryFooter;
- (BOOL)hasStatus;
- (BOOL)hasBoosters;
- (BOOL)hasFeatureRows;
- (BOOL)canLoadMoreBoosters;
- (void)loadMoreBoosters;
- (void)selectItem:(id<TGProfileBoostsItem>)item;

@end
