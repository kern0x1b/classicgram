#import "TGFrozenAccountDataSource.h"
#import "TGClient.h"
#import "TGClient+Account.h"
#import "TGTableScreenController.h"
#import "TGWebViewController.h"
#import "TGSettingsService.h"

@implementation TGFrozenAccountDataSource

- (long long)deletionDate {
	return [TGSettingsService freezeDeletionDate];
}

- (BOOL)hasAppealLink {
	return [TGSettingsService freezeAppealLink].length > 0;
}

- (NSArray *)violationRows {
	return @[];
}

- (NSArray *)readOnlyRows {
	return @[];
}

- (void)appealPressed {
	NSString *link = [TGSettingsService freezeAppealLink];
	if (link.length)
		[TGWebViewController openURLString:link fromViewController:self.controller];
}

@end
