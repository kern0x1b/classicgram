#import "TGFrozenAccountDataSource.h"
#import "TGClient.h"
#import "TGClient+Account.h"
#import "TGTableScreenController.h"
#import "TGWebViewController.h"

@implementation TGFrozenAccountDataSource

- (long long)deletionDate {
	return [[TGClient shared] freezeDeletionDate];
}

- (BOOL)hasAppealLink {
	return [[TGClient shared] freezeAppealLink].length > 0;
}

- (NSArray *)violationRows {
	return @[];
}

- (NSArray *)readOnlyRows {
	return @[];
}

- (void)appealPressed {
	NSString *link = [[TGClient shared] freezeAppealLink];
	if (link.length)
		[TGWebViewController openURLString:link fromViewController:self.controller];
}

@end
