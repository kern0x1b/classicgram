#import "TGProxyViewController.h"
#import "TGProxyListBridge.h"
#import "TGActionSheet.h"

@class TDSeconds;
@class TDError;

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
