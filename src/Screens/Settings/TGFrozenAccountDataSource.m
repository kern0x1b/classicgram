#import "TGFrozenAccountDataSource.h"
#import "TGClient.h"
#import "TGClient+Account.h"
#import "TGLocalization.h"
#import "TGTableScreenController.h"
#import "TGWebViewController.h"

@interface TGFrozenAccountDataSource ()
@property (nonatomic, copy, readwrite) NSString *appealFooterText;
@end

@implementation TGFrozenAccountDataSource

- (instancetype)init {
	self = [super init];
	if (self)
		[self refreshAppealFooterText];
	return self;
}

- (void)refreshAppealFooterText {
	long long deletionDate = [[TGClient shared] freezeDeletionDate];
	NSString *deletionText = deletionDate > 0
		? [NSDateFormatter localizedStringFromDate:
				  [NSDate dateWithTimeIntervalSince1970:(NSTimeInterval)deletionDate]
										 dateStyle:NSDateFormatterMediumStyle
										 timeStyle:NSDateFormatterNoStyle]
		: @"";
	self.appealFooterText = deletionText.length
		? [NSString stringWithFormat:
				  TGL(@"FrozenAccount.Appeal.Text",
					  @"Appeal before %@, or your account will be deleted."),
			  deletionText]
		: TGL(@"FrozenAccount.SubmitAppeal", @"Submit an Appeal");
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
