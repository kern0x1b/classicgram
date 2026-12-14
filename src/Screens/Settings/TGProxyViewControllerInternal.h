#import "TGProxyViewController.h"
#import "TGProxyListBridge.h"
#import "TGActionSheet.h"
#import "TGProxyHelpers.h"

@class TGQRViewController;
@class TDSeconds;
@class TDError;
@class TDAddedProxy;

@interface TGProxyViewController () <TGProxyListHandler>
@property (nonatomic, strong) TGProxyListBridge *list;
@property (nonatomic, strong) NSArray *proxies;
@property (nonatomic, strong) NSMutableDictionary *pings;
@property (nonatomic, strong) NSMutableDictionary *pingErrors;
@property (nonatomic, strong) TDSeconds *directPing;
@property (nonatomic, strong) TDError *directPingError;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL pinging;
@property (nonatomic, strong) TGActionSheet *currentActionSheet;
@property (nonatomic, assign) NSInteger pendingProxyId;
@property (nonatomic, assign) BOOL broadcasting;
@property (nonatomic, strong) NSString *pasteboardLink;
@property (nonatomic, strong) id connectionStateObserverToken;
@property (nonatomic, strong) id proxyListChangedObserverToken;
@end

@interface TGProxyViewController (Data)
- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)reload;
- (NSDictionary *)directModel;
- (NSArray *)proxyModels;
- (void)refreshListModels;
- (TDAddedProxy *)enabledProxy;
- (TDAddedProxy *)proxyWithId:(NSInteger)proxyId;
@end

@interface TGProxyViewController (Pings)
- (void)measurePings;
- (NSString *)pingTextForProxy:(TDAddedProxy *)proxy;
@end

@interface TGProxyViewController (Status)
- (NSString *)statusText;
- (NSString *)statusDetail;
- (NSString *)proxiesFooter;
- (BOOL)hasPasteboardLink;
@end

@interface TGProxyViewController (ListHandler)
- (void)selectModel:(NSDictionary *)model;
- (void)longPressModel:(NSDictionary *)model;
- (void)removeModel:(NSDictionary *)model;
- (void)addTapped;
- (void)scanTapped;
- (void)pasteTapped;
@end

@interface TGProxyViewController (Actions)
- (void)enableProxy:(TDAddedProxy *)proxy;
- (void)disable;
- (void)deleteProxy:(TDAddedProxy *)proxy;
- (void)shareLinkForProxy:(TDAddedProxy *)proxy;
@end

@interface TGProxyViewController (Import)
- (BOOL)looksLikeProxyLink:(NSString *)payload;
- (void)openProxyFormForScannedLink:(NSString *)link scanner:(TGQRViewController *)scanner;
- (void)scanProxyCode;
- (void)addFromPasteboardLink;
@end

@interface TGProxyViewController (Form)
- (void)presentFormForProxy:(TDAddedProxy *)proxy;
- (void)presentFormForProxy:(TDAddedProxy *)proxy withLink:(NSString *)link;
@end

@interface TGProxyViewController (Sheet)
- (void)showSheetForProxy:(TDAddedProxy *)proxy atRowWithIdentifier:(NSString *)identifier;
- (CGRect)anchorRectForRowWithIdentifier:(NSString *)identifier;
@end

