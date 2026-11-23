#import <Foundation/Foundation.h>
#import "TGConnectedWebsitesBridge.h"

@class TGConnectedWebsitesItem;

@protocol TGConnectedWebsitesListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (NSString *)headerText;
- (NSString *)footerText;
- (BOOL)hasWebsites;
- (void)disconnectAllWithCompletion:(void (^)(BOOL success))completion;
- (void)disconnectSiteAt:(NSInteger)value;

@end

@interface TGConnectedWebsitesListItem : NSObject <TGConnectedWebsitesItem>

@property (nonatomic, assign) long long siteId;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) TGConnectedWebsitesItem *model;

@end

@interface TGConnectedWebsitesListBridge : NSObject <TGConnectedWebsitesBridge>

@property (nonatomic, weak) id<TGConnectedWebsitesListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
