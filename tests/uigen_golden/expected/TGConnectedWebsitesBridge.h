#import <Foundation/Foundation.h>
#import "TGConnectedWebsitesContent.h"

@protocol TGConnectedWebsitesItem <NSObject>

@property (nonatomic, readonly, assign) long long siteId;
@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGConnectedWebsitesBridge <NSObject>

- (TGConnectedWebsitesContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)headerText;
- (NSString *)footerText;
- (BOOL)hasWebsites;
- (void)disconnectAllWithCompletion:(void (^)(BOOL success))completion;
- (void)disconnectSiteAt:(NSInteger)value;

@end
