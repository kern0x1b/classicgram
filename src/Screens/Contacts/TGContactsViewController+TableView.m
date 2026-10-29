#import "TDUser.h"
#import "TGContactsViewControllerInternal.h"
#import "TGContactRowData.h"
#import "TGTableSection.h"
#import "TGTableRow.h"

@implementation TGContactsViewController (TableView)

- (TDUser *)userAtIndexPath:(NSIndexPath *)indexPath {
	NSArray *sections = self.screen.sections;
	if (indexPath.section < 0 || indexPath.section >= (NSInteger)sections.count)
		return nil;
	NSArray *rows = ((TGTableSection *)sections[indexPath.section]).rows;
	if (indexPath.row < 0 || indexPath.row >= (NSInteger)rows.count)
		return nil;
	id data = ((TGTableRow *)rows[indexPath.row]).componentData;
	return [data isKindOfClass:TGContactRowData.class] ? ((TGContactRowData *)data).user : nil;
}

@end
