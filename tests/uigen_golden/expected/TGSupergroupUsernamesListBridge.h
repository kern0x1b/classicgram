#import <Foundation/Foundation.h>
#import "TGSupergroupUsernamesBridge.h"

@class NSDictionary;

@protocol TGSupergroupUsernamesListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (void)selectActiveModel:(NSDictionary *)model;
- (void)selectDisabledModel:(NSDictionary *)model;
- (NSString *)activeHeader;
- (NSString *)disabledHeader;
- (BOOL)hasDisabled;

@end

@interface TGSupergroupUsernamesListItem : NSObject <TGSupergroupUsernamesItem>

@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) NSInteger position;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGSupergroupUsernamesListBridge : NSObject <TGSupergroupUsernamesBridge>

@property (nonatomic, weak) id<TGSupergroupUsernamesListHandler> handler;
@property (nonatomic, copy) NSArray *activeModels;
@property (nonatomic, copy) NSArray *disabledModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
