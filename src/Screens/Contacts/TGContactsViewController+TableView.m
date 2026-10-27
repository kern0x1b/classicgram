#import "TGContactsViewControllerInternal.h"
#import "TGContactRowData.h"
#import "TGTableSection.h"
#import "TGTableRow.h"

@implementation TGContactsViewController (TableView)

- (NSDictionary *)userAtIndexPath:(NSIndexPath *)indexPath {
	NSArray *sections = self.screen.sections;
	if (indexPath.section < 0 || indexPath.section >= (NSInteger)sections.count)
		return nil;
	NSArray *rows = ((TGTableSection *)sections[indexPath.section]).rows;
	if (indexPath.row < 0 || indexPath.row >= (NSInteger)rows.count)
		return nil;
	id data = ((TGTableRow *)rows[indexPath.row]).componentData;
	return [data isKindOfClass:TGContactRowData.class] ? ((TGContactRowData *)data).user : nil;
}

- (void)tableView:(UITableView *)tableView willDisplayCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)indexPath {
	[super tableView:tableView willDisplayCell:cell forRowAtIndexPath:indexPath];
	NSDictionary *u = [self userAtIndexPath:indexPath];
	if (!u)
		return;
	[self loadBadgesForUser:u];
	[self requestPhotoForUser:u];
}

- (NSInteger)tableView:(UITableView *)tableView sectionForSectionIndexTitle:(NSString *)title atIndex:(NSInteger)index {
	if ([title isEqualToString:UITableViewIndexSearch])
		return [super tableView:tableView sectionForSectionIndexTitle:title atIndex:index];
	NSString *identifier = [@"letter_" stringByAppendingString:title];
	NSArray *sections = self.screen.sections;
	for (NSUInteger section = 0; section < sections.count; section++) {
		if ([((TGTableSection *)sections[section]).identifier isEqualToString:identifier])
			return (NSInteger)section;
	}
	return 0;
}

@end
