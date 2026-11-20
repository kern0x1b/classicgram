#import <Foundation/Foundation.h>
#import "TGStorageChatContent.h"

@protocol TGStorageChatItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, assign) NSInteger rowId;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGStorageChatBridge <NSObject>

- (TGStorageChatContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (BOOL)cacheIsLoading;
- (BOOL)cacheLoadFailed;
- (BOOL)canClear;
- (NSString *)fileCountText;
- (NSString *)screenTitle;
- (BOOL)showsStatistics;
- (NSString *)sizeText;
- (void)clearCacheWithCompletion:(void (^)(BOOL success))completion;
- (void)retryPressed;

@end
