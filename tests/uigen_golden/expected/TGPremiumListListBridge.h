#import <Foundation/Foundation.h>
#import "TGPremiumListBridge.h"

@class NSDictionary;

@protocol TGPremiumListListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(NSDictionary *)model;
- (NSString *)screenTitle;
- (NSString *)statusText;
- (BOOL)isLoadingWithoutRows;

@end

@interface TGPremiumListListItem : NSObject <TGPremiumListItem>

@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) BOOL isLevel;
@property (nonatomic, assign) BOOL isLoadMore;
@property (nonatomic, assign) BOOL isPlain;
@property (nonatomic, assign) BOOL isTappable;
@property (nonatomic, assign) long long position;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) NSDictionary *model;

@end

@interface TGPremiumListListBridge : NSObject <TGPremiumListBridge>

@property (nonatomic, weak) id<TGPremiumListListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
