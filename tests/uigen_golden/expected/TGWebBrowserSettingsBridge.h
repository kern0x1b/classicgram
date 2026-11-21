#import <Foundation/Foundation.h>
#import "TGWebBrowserSettingsContent.h"

@protocol TGWebBrowserSettingsItem <NSObject>

@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, assign) long long rowId;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, copy) NSString *url;

@end

@protocol TGWebBrowserSettingsBridge <NSObject>

- (TGWebBrowserSettingsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (BOOL)opensLinksExternally;
- (NSString *)inAppHeader;
- (NSString *)inAppFooter;
- (NSString *)externalHeader;
- (BOOL)hasExceptions;
- (void)addException;
- (void)deleteAllExceptions;
- (void)setOpensLinksExternally:(BOOL)value completion:(void (^)(BOOL success))completion;
- (void)removeItem:(id<TGWebBrowserSettingsItem>)item;

@end
