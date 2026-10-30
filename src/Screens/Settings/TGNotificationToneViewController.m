#import "TGNotificationToneViewController.h"
#import "TGNotificationToneScreen.h"
#import "TGNotificationManager.h"
#import "TGNotificationTone.h"
#import "TGTableRow.h"
#import "TGStrings.h"

@interface TGNotificationToneViewController () <TGNotificationToneScreenSource>

@end

@implementation TGNotificationToneViewController

- (NSArray *)toneRows {
	__weak typeof(self) weakSelf = self;
	NSArray *ids = [TGNotificationTone builtInToneIds];
	NSArray *names = [TGNotificationTone builtInToneNames];
	long long selected = [TGNotificationTone selectedToneId];
	NSMutableArray *rows = [NSMutableArray array];

	TGTableRow *defaultRow = [TGTableRow actionRowWithIdentifier:@"tone.default"
		title:TGStr_UserInfo_NotificationsDefault()
		enabled:YES
		action:^{
			[TGNotificationTone setSelectedToneId:TGNotificationToneSystem];
			[weakSelf refreshScreen];
		}];
	[rows addObject:[[defaultRow styledWithTitleStyle:TGTableTextStyleBold17
		detailStyle:TGTableTextStyleSystem
		detailLines:1
		disclosed:NO] checkedWhen:![ids containsObject:@(selected)]]];

	for (NSUInteger index = 0; index < ids.count && index < names.count; index++) {
		long long toneId = [ids[index] longLongValue];
		NSString *identifier = [NSString stringWithFormat:@"tone.%lld", toneId];
		TGTableRow *row = [TGTableRow actionRowWithIdentifier:identifier
			title:names[index]
			enabled:YES
			action:^{
				[TGNotificationTone setSelectedToneId:toneId];
				[TGNotificationManager previewToneId:toneId];
				[weakSelf refreshScreen];
			}];
		[rows addObject:[[row styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:NO] checkedWhen:toneId == selected]];
	}
	return rows;
}

@end
