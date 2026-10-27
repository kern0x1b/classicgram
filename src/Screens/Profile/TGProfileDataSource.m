#import "TGProfileDataSource.h"
#import "TGProfileDataSourceInternal.h"
#import "TGProfileViewController.h"
#import "TGProfileViewControllerInternal.h"
#import "TGContactsService.h"
#import "TGProfileSectionMetrics.h"

@implementation TGProfileDataSource

- (TGTableStyle)tableStyle {
	return TGTableStyleGrouped;
}

- (NSString *)pageTitle {
	return [self.controller profileTitle];
}

- (NSArray *)sections {
	TGProfileViewController *controller = self.controller;
	NSMutableArray *sections = [NSMutableArray array];
	if (controller.canPostStory)
		[sections addObject:[self storySection]];
	[sections addObject:[self detailsSection]];
	[sections addObject:[self actionsSection]];
	if (controller.personalChatId)
		[sections addObject:[self personalSection]];
	if (controller.manageRows.count)
		[sections addObject:[self manageSection]];
	if (controller.members.count)
		[sections addObject:[self membersSection]];
	[sections addObject:[self mediaSection]];
	if (controller.userId && controller.contact)
		[sections addObject:[self deleteSection]];
	for (NSUInteger index = 0; index < sections.count; index++)
		[self sizeSection:sections[index] first:index == 0];
	return sections;
}

- (void)sizeSection:(TGTableSection *)section first:(BOOL)first {
	TGProfileViewController *controller = self.controller;
	BOOL isSecret = controller.chatId != 0 && [TGContactsService isSecretChat:controller.chatId];
	BOOL isEmpty = section.rows.count == 0;
	[section overrideUntitledHeaderHeight:TGProfileSectionHeaderHeight(section.identifier, first,
		[controller isGroupProfile], isSecret, isEmpty, controller.details.count > 0)];
	[section overrideUntitledFooterHeight:[self footerHeightForSection:section]];
}

- (CGFloat)footerHeightForSection:(TGTableSection *)section {
	if (section.rows.count == 0)
		return 0;
	if ([self.controller isGroupProfile])
		return 1;
	if ([section.identifier isEqualToString:@"details"])
		return 0;
	return 1 + ([UIScreen mainScreen].scale > 1.5f ? 0.5f : 1.0f);
}

@end
