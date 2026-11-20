#import <Foundation/Foundation.h>
#import "TGProxyBridge.h"

@class NSDictionary;

@protocol TGProxyListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(NSDictionary *)model;
- (void)longPressModel:(NSDictionary *)model;
- (void)removeModel:(NSDictionary *)model;
- (BOOL)hasPasteboardLink;
- (NSString *)proxiesFooter;
- (NSString *)statusDetail;
- (NSString *)statusText;
- (void)addTapped;
- (void)pasteTapped;
- (void)scanTapped;

@end

@interface TGProxyListItem : NSObject <TGProxyItem>

@property (nonatomic, assign) BOOL checked;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, assign) BOOL isDirect;
@property (nonatomic, assign) BOOL isProxy;
@property (nonatomic, assign) BOOL removable;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) NSDictionary *model;

@end

@interface TGProxyListBridge : NSObject <TGProxyBridge>

@property (nonatomic, weak) id<TGProxyListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
