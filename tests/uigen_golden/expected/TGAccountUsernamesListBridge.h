#import <Foundation/Foundation.h>
#import "TGAccountUsernamesBridge.h"

@class NSString;

@protocol TGAccountUsernamesListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (void)selectActiveModel:(NSString *)model;
- (void)selectDisabledModel:(NSString *)model;
- (NSString *)activeHeader;
- (NSString *)disabledHeader;
- (BOOL)hasDisabled;

@end

@interface TGAccountUsernamesListItem : NSObject <TGAccountUsernamesItem>

@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *username;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGAccountUsernamesListBridge : NSObject <TGAccountUsernamesBridge>

@property (nonatomic, weak) id<TGAccountUsernamesListHandler> handler;
@property (nonatomic, copy) NSArray *activeModels;
@property (nonatomic, copy) NSArray *disabledModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
