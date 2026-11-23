#import <Foundation/Foundation.h>
#import "TGGroupPermissionsBridge.h"

@class NSDictionary;

@protocol TGGroupPermissionsListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (BOOL)isSelectedModel:(NSDictionary *)model;
- (void)setModel:(NSDictionary *)model on:(BOOL)on;
- (void)commit:(void (^)(NSError *error))completion;

@end

@interface TGGroupPermissionsListItem : NSObject <TGGroupPermissionsItem>

@property (nonatomic, assign) BOOL selected;
@property (nonatomic, copy) NSString *key;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) NSDictionary *model;

@end

@interface TGGroupPermissionsListBridge : NSObject <TGGroupPermissionsBridge>

@property (nonatomic, weak) id<TGGroupPermissionsListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
