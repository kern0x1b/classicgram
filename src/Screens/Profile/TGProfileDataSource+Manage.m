#import "TGProfileDataSourceInternal.h"
#import "TGProfileViewController.h"
#import "TGProfileViewControllerInternal.h"
#import "TGLocalization.h"
#import "TGStrings.h"

@implementation TGProfileDataSource (Manage)

- (TGTableSection *)personalSection {
	TGProfileViewController *controller = self.controller;
	__weak TGProfileViewController *weakController = controller;
	TGTableSection *section = [TGTableSection sectionWithIdentifier:@"personal" header:nil footer:nil];
	NSString *title = controller.personalChatTitle ?: TGStr_Channel_Setup_Title();
	[section addRow:[TGTableRow disclosureRowWithIdentifier:@"personal"
													  title:title
													 detail:nil
													 action:^{
		[weakController openChatId:weakController.personalChatId title:weakController.personalChatTitle];
	}]];
	return section;
}

- (TGTableSection *)manageSection {
	TGTableSection *section = [TGTableSection sectionWithIdentifier:@"manage" header:nil footer:nil];
	for (NSArray *item in self.controller.manageRows)
		[section addRow:[self rowForManageItem:item]];
	return section;
}

- (TGTableRow *)rowForManageItem:(NSArray *)item {
	NSString *action = item.count > 1 ? item[1] : nil;
	NSString *title = item.count > 0 ? item[0] : nil;
	NSString *detail = item.count > 2 ? item[2] : nil;
	__weak TGProfileViewController *weakController = self.controller;
	if ([action isEqualToString:@"viewastopics"])
		return [TGTableRow switchRowWithIdentifier:@"manage-viewastopics"
											 title:title
												on:weakController.viewAsTopics
										   changed:^(BOOL on) { [weakController applyViewAsTopics:on]; }];
	return [TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"manage-%@", action]
											 title:title
											detail:detail
											action:^{ [weakController openManageAction:action]; }];
}

@end
