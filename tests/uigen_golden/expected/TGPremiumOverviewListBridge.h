#import <Foundation/Foundation.h>
#import "TGPremiumOverviewBridge.h"

@class TGPremiumRow;

@protocol TGPremiumOverviewListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (void)selectBoostRowsModel:(TGPremiumRow *)model;
- (void)selectFeatureRowsModel:(TGPremiumRow *)model;
- (void)selectGiftCodeRowsModel:(TGPremiumRow *)model;
- (void)selectLimitRowsModel:(TGPremiumRow *)model;
- (NSString *)accountFooter;
- (NSString *)featuresFooter;
- (NSString *)boostsFooter;
- (void)reloadTapped;

@end

@interface TGPremiumOverviewListItem : NSObject <TGPremiumOverviewItem>

@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) BOOL isActionSubtitle;
@property (nonatomic, assign) BOOL isActionValue;
@property (nonatomic, assign) BOOL isDisabledSubtitle;
@property (nonatomic, assign) BOOL isDisclosure;
@property (nonatomic, assign) BOOL isLoading;
@property (nonatomic, assign) BOOL isPlainValue;
@property (nonatomic, assign) long long rowId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGPremiumOverviewListBridge : NSObject <TGPremiumOverviewBridge>

@property (nonatomic, weak) id<TGPremiumOverviewListHandler> handler;
@property (nonatomic, copy) NSArray *accountRowsModels;
@property (nonatomic, copy) NSArray *boostRowsModels;
@property (nonatomic, copy) NSArray *featureRowsModels;
@property (nonatomic, copy) NSArray *giftCodeRowsModels;
@property (nonatomic, copy) NSArray *limitRowsModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
