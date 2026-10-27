#import "TGNewGroupMemberRowCell.h"
#import "TGNewGroupMemberData.h"
#import "TGTheme.h"

@implementation TGNewGroupMemberRowCell

- (void)configureWithSlotData:(id<TGTableSlotData>)data {
	TGNewGroupMemberData *member = (TGNewGroupMemberData *)data;
	self.textLabel.font = [UIFont systemFontOfSize:19];
	self.textLabel.text = member.title;
	self.backgroundColor = [[TGTheme shared] listBackgroundColour];
	self.accessoryType = member.selected ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
}

@end
