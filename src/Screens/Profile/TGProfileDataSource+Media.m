#import "TGProfileDataSourceInternal.h"
#import "TGProfileViewController.h"
#import "TGProfileViewControllerInternal.h"
#import "TGLocalization.h"
#import "TGStrings.h"

@implementation TGProfileDataSource (Media)

- (TGTableSection *)mediaSection {
	TGProfileViewController *controller = self.controller;
	TGTableSection *section = [TGTableSection sectionWithIdentifier:@"media" header:nil footer:nil];
	__weak TGProfileViewController *weakController = controller;
	if (controller.chatId) {
		[section addRow:[TGTableRow switchRowWithIdentifier:@"notifications"
													  title:TGStr_Notifications_Title()
														 on:!controller.muted
													changed:^(BOOL on) { [weakController setNotificationsOn:on]; }]];
	}
	BOOL loaded = controller.photosLoaded && controller.filesLoaded;
	NSString *count = loaded
		? [NSString stringWithFormat:@"%lu", (unsigned long)(controller.photoCount + controller.fileCount)]
		: nil;
	TGTableRow *shared = [TGTableRow disclosureRowWithIdentifier:@"shared-media"
														   title:TGStr_GroupInfo_SharedMedia()
														  detail:count
														  action:^{ [weakController openSharedMedia]; }];
	[section addRow:[shared busyWhen:!loaded]];
	return section;
}

@end
