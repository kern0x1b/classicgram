#import <Foundation/Foundation.h>
#import "TGAutosaveContent.h"

@protocol TGAutosaveItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, assign) BOOL isException;
@property (nonatomic, readonly, assign) BOOL isPlaceholder;
@property (nonatomic, readonly, assign) BOOL on;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGAutosaveBridge <NSObject>

- (TGAutosaveContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (BOOL)autosaveFailed;
- (BOOL)isLoading;
- (void)confirmClearAutosaveExceptions;
- (void)retryPressed;
- (void)toggleItem:(id<TGAutosaveItem>)item on:(BOOL)on;

@end
