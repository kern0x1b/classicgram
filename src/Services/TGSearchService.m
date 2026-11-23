#import "TDLib.h"
#import "TGSearchService.h"

@implementation TGSearchService

+ (void)clearRecentTagsWithCompletion:(void (^)(TDError *_Nullable error))completion {
	[self clearSearchedForTagsWithClearCashtags:NO completion:^(__unused TDOk *ok, TDError *error) {
		if (error != nil) {
			if (completion)
				completion(error);
			return;
		}
		[self clearSearchedForTagsWithClearCashtags:YES completion:^(__unused TDOk *cashtagsOk, TDError *cashtagsError) {
			if (completion)
				completion(cashtagsError);
		}];
	}];
}

@end
