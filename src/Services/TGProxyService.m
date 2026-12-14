#import "TGProxyService+Facade.h"
#import "TGProxyService.h"
#import "TDLib.h"
#import "TGSettingsService.h"

@implementation TGProxyService

+ (void)storeProxy:(TDProxy *)proxy existingId:(NSInteger)existingId completion:(void (^)(TDAddedProxy *stored, TDError *error))completion {
	if (existingId > 0) {
		[TGSettingsService activeProxyWithCompletion:^(TDAddedProxy *active, TDError *error) {
			if (error) {
				completion(nil, error);
				return;
			}
			[self editProxy:existingId to:proxy enable:active.identifier == existingId completion:completion];
		}];
	} else {
		[self proxiesWithCompletion:^(TDAddedProxies *list, TDError *error) {
			if (error) {
				completion(nil, error);
				return;
			}
			[self addProxy:proxy enable:list.proxies.count == 0 completion:completion];
		}];
	}
}

@end
