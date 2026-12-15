#import <Foundation/Foundation.h>

@class TDAddedProxy;
@class TDError;

BOOL TGProxyIsSupported(TDAddedProxy *proxy);
NSString *TGProxyPasteboardLink(void);
NSString *TGProxyServerLine(TDAddedProxy *added);
void TGProxyShowError(TDError *error);
