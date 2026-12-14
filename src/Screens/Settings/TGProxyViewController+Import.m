#import "TGProxyViewController+Import.h"
#import "TGProxyViewControllerInternal.h"
#import "TGProxyService.h"
#import "TGQRViewController.h"
#import "TDLib.h"
#import "TGProxyHelpers.h"
#import "TGProxyViewController+Form.h"

@implementation TGProxyViewController (Import)

- (BOOL)looksLikeProxyLink:(NSString *)payload {
	NSString *text = [payload stringByTrimmingCharactersInSet:
			[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if (!text.length)
		return NO;
	if ([text rangeOfString:@"tg://proxy"].location == 0)
		return YES;
	if ([text rangeOfString:@"tg://socks"].location == 0)
		return YES;
	if ([text rangeOfString:@"t.me/proxy"].location != NSNotFound)
		return YES;
	return [text rangeOfString:@"t.me/socks"].location != NSNotFound;
}

- (void)openProxyFormForScannedLink:(NSString *)link scanner:(TGQRViewController *)scanner {
	__weak typeof(self) weakSelf = self;
	__weak TGQRViewController *weakScanner = scanner;
	[TGProxyService proxyFromLink:link completion:^(TDProxy *proxy, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error || !proxy) {
			[weakScanner resumeScanning];
			return;
		}
		[strongSelf.navigationController popToViewController:strongSelf animated:NO];
		[strongSelf presentFormForProxy:nil withLink:link];
	}];
}

- (void)scanProxyCode {
	TGQRViewController *scanner = [[TGQRViewController alloc] init];
	__weak typeof(self) weakSelf = self;
	__weak TGQRViewController *weakScanner = scanner;
	scanner.onCode = ^BOOL(NSString *payload) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || ![strongSelf looksLikeProxyLink:payload])
			return NO;
		[strongSelf openProxyFormForScannedLink:payload scanner:weakScanner];
		return YES;
	};
	[self.navigationController pushViewController:scanner animated:YES];
}

- (void)addFromPasteboardLink {
	NSString *link = TGProxyPasteboardLink();
	if (!link.length) {
		self.pasteboardLink = nil;
		[self refreshScreen];
		return;
	}

	__weak typeof(self) weakSelf = self;
	[TGProxyService proxyFromLink:link completion:^(TDProxy *proxy, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error || !proxy) {
			strongSelf.pasteboardLink = nil;
			[strongSelf refreshScreen];
			return;
		}
		[strongSelf presentFormForProxy:nil withLink:link];
	}];
}

@end
