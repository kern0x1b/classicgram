#import <Foundation/Foundation.h>
#import "TGWebBrowserSettingsBridge.h"

@class TDWebDomainException;

@protocol TGWebBrowserSettingsListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (void)removeExternalRowsModel:(TDWebDomainException *)model;
- (void)removeInAppRowsModel:(TDWebDomainException *)model;
- (BOOL)opensLinksExternally;
- (NSString *)inAppHeader;
- (NSString *)inAppFooter;
- (NSString *)externalHeader;
- (BOOL)hasExceptions;
- (void)addException;
- (void)deleteAllExceptions;
- (void)setOpensLinksExternally:(BOOL)value completion:(void (^)(BOOL success))completion;

@end

@interface TGWebBrowserSettingsListItem : NSObject <TGWebBrowserSettingsItem>

@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) long long rowId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *url;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGWebBrowserSettingsListBridge : NSObject <TGWebBrowserSettingsBridge>

@property (nonatomic, weak) id<TGWebBrowserSettingsListHandler> handler;
@property (nonatomic, copy) NSArray *externalRowsModels;
@property (nonatomic, copy) NSArray *inAppRowsModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
