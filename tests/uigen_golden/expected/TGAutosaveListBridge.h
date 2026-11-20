#import <Foundation/Foundation.h>
#import "TGAutosaveBridge.h"

@class NSDictionary;

@protocol TGAutosaveListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (void)setChannelRowsModel:(NSDictionary *)model on:(BOOL)on;
- (void)setGroupRowsModel:(NSDictionary *)model on:(BOOL)on;
- (void)setPrivateRowsModel:(NSDictionary *)model on:(BOOL)on;
- (BOOL)autosaveFailed;
- (BOOL)isLoading;
- (void)confirmClearAutosaveExceptions;
- (void)retryPressed;

@end

@interface TGAutosaveListItem : NSObject <TGAutosaveItem>

@property (nonatomic, copy) NSString *detail;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, assign) BOOL isException;
@property (nonatomic, assign) BOOL isPlaceholder;
@property (nonatomic, assign) BOOL on;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGAutosaveListBridge : NSObject <TGAutosaveBridge>

@property (nonatomic, weak) id<TGAutosaveListHandler> handler;
@property (nonatomic, copy) NSArray *channelRowsModels;
@property (nonatomic, copy) NSArray *exceptionRowsModels;
@property (nonatomic, copy) NSArray *groupRowsModels;
@property (nonatomic, copy) NSArray *privateRowsModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
