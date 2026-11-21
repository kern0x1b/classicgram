#import <Foundation/Foundation.h>
#import "TGSessionsBridge.h"

@class TDSession;

@protocol TGSessionsListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (void)selectOtherRowsModel:(TDSession *)model;
- (BOOL)hasCurrent;
- (BOOL)hasOthers;
- (BOOL)isLoading;
- (BOOL)loadFailed;
- (BOOL)isLoaded;
- (NSString *)othersTitle;
- (NSString *)ttlTitle;
- (void)confirmTerminateAll;
- (void)scanLoginCode;
- (void)showTtlPicker;
- (void)terminateRowAt:(NSInteger)value;

@end

@interface TGSessionsListItem : NSObject <TGSessionsItem>

@property (nonatomic, assign) BOOL confirmed;
@property (nonatomic, assign) long long identifier;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) BOOL unconfirmed;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGSessionsListBridge : NSObject <TGSessionsBridge>

@property (nonatomic, weak) id<TGSessionsListHandler> handler;
@property (nonatomic, copy) NSArray *currentRowsModels;
@property (nonatomic, copy) NSArray *otherRowsModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
