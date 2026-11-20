#import <Foundation/Foundation.h>
#import "TGDataUsageContent.h"

@protocol TGDataUsageItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, assign) long long rowId;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGDataUsageBridge <NSObject>

- (TGDataUsageContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (BOOL)loadFailed;
- (NSString *)resetResultText;
- (BOOL)hasUsage;
- (BOOL)isUsageLoading;
- (NSString *)resetFooter;
- (void)resetUsageWithCompletion:(void (^)(BOOL success))completion;
- (void)retryPressed;

@end
