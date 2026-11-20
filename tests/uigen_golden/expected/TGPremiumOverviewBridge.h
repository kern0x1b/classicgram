#import <Foundation/Foundation.h>
#import "TGPremiumOverviewContent.h"

@protocol TGPremiumOverviewItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, assign) BOOL isActionSubtitle;
@property (nonatomic, readonly, assign) BOOL isActionValue;
@property (nonatomic, readonly, assign) BOOL isDisabledSubtitle;
@property (nonatomic, readonly, assign) BOOL isDisclosure;
@property (nonatomic, readonly, assign) BOOL isLoading;
@property (nonatomic, readonly, assign) BOOL isPlainValue;
@property (nonatomic, readonly, assign) long long rowId;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGPremiumOverviewBridge <NSObject>

- (TGPremiumOverviewContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)accountFooter;
- (NSString *)featuresFooter;
- (NSString *)boostsFooter;
- (void)reloadTapped;
- (void)selectItem:(id<TGPremiumOverviewItem>)item;

@end
