#import "TGProxyViewController.h"
#import "TGNotificationCatalog.h"
#import "TGProxyListBridge.h"
#import "TGProxyFields.h"
#import "TGProxyEditController.h"
#import "TGProxyEditListBridge.h"
#import "TGProxyEditFields.h"
#import "TGFriendlyError.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Network.h"
#import "TGProxyService.h"
#import "TGSettingsService.h"
#import "TGTheme.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGQRViewController.h"
#import "TGProxyLinkInText.h"
#import "TDLib.h"
#import "TGNetworkDerivation.h"

BOOL TGProxyIsSupported(TDAddedProxy *proxy) {
	switch (TGNetworkProxyKind(proxy.proxy.type)) {
		case TDProxyTypeKindProxyTypeMtproto:
		case TDProxyTypeKindProxyTypeHttp:
		case TDProxyTypeKindProxyTypeSocks5:
			return YES;
		case TDProxyTypeKindProxyTypeWeb:
		case TDProxyTypeKindUnknown:
			return NO;
	}
}

NSString *TGProxyPasteboardLink(void) {
	UIPasteboard *board = [UIPasteboard generalPasteboard];
	NSString *link = TGProxyLinkInText(board.string);
	if (link)
		return link;
	for (NSURL *url in board.URLs) {
		if (![url isKindOfClass:[NSURL class]])
			continue;
		link = TGProxyLinkInText([url absoluteString]);
		if (link)
			return link;
	}
	return nil;
}

NSString *TGProxyServerLine(TDAddedProxy *added) {
	NSString *server = added.proxy.server;
	NSInteger port = added.proxy.port;
	if (!server.length)
		return TGStr_SocksProxySetup_UnnamedProxy();
	if (port <= 0)
		return server;
	return [NSString stringWithFormat:@"%@:%d", server, (int)port];
}

void TGProxyShowError(TDError *error) {
	[[[TGAlertView alloc] initWithTitle:TGStr_Error_Proxy() message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()) delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
}
