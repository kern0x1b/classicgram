#import "TGProfileDataSourceInternal.h"
#import "TGProfileViewController.h"
#import "TGProfileViewControllerInternal.h"
#import "TGProfileButtonsRowData.h"
#import "TGLocalization.h"
#import "TGStrings.h"

@implementation TGProfileDataSource (Actions)

- (TGTableSection *)storySection {
	TGTableSection *section = [TGTableSection sectionWithIdentifier:@"story" header:nil footer:nil];
	[section addRow:[self buttonsRowWithIdentifier:@"story" height:(NSInteger)kButtonsRowHeight
		leftKey:@"story" leftTitle:TGStr_Story_Privacy_PostStory() leftEnabled:YES
		rightKey:nil rightTitle:nil rightEnabled:NO]];
	return section;
}

- (TGTableSection *)actionsSection {
	TGTableSection *section = [TGTableSection sectionWithIdentifier:@"actions" header:nil footer:nil];
	NSArray *items = [self.controller actionItems];
	NSInteger rowCount = ((NSInteger)items.count + 1) / 2;
	for (NSInteger row = 0; row < rowCount; row++) {
		NSDictionary *left = items[row * 2];
		BOOL hasRight = row * 2 + 1 < (NSInteger)items.count;
		NSDictionary *right = hasRight ? items[row * 2 + 1] : nil;
		BOOL lastRow = row + 1 >= rowCount;
		CGFloat height = lastRow ? kButtonsRowHeight : kButtonsRowHeight + kButtonsRowGutter;
		[section addRow:[self buttonsRowWithIdentifier:[NSString stringWithFormat:@"actions-%ld", (long)row]
											   height:(NSInteger)height
											  leftKey:left[@"action"]
											leftTitle:left[@"title"]
										  leftEnabled:!TGProfileBool(left[@"disabled"])
											 rightKey:right[@"action"]
										   rightTitle:right[@"title"]
										 rightEnabled:right != nil && !TGProfileBool(right[@"disabled"])]];
	}
	return section;
}

- (TGTableSection *)deleteSection {
	TGTableSection *section = [TGTableSection sectionWithIdentifier:@"delete" header:nil footer:nil];
	__weak TGProfileViewController *weakController = self.controller;
	[section addRow:[TGTableRow destructiveRowWithIdentifier:@"delete"
													   title:TGStr_UserInfo_DeleteContact()
													 enabled:YES
													  action:^{ [weakController deleteContactTapped]; }]];
	return section;
}

- (TGTableRow *)buttonsRowWithIdentifier:(NSString *)identifier
								  height:(NSInteger)height
								 leftKey:(NSString *)leftKey
							   leftTitle:(NSString *)leftTitle
							 leftEnabled:(BOOL)leftEnabled
								rightKey:(NSString *)rightKey
							  rightTitle:(NSString *)rightTitle
							rightEnabled:(BOOL)rightEnabled {
	TGProfileButtonsRowData *data = [[TGProfileButtonsRowData alloc] init];
	data.leftKey = leftKey;
	data.leftTitle = leftTitle;
	data.leftEnabled = leftEnabled;
	data.rightKey = rightKey;
	data.rightTitle = rightTitle;
	data.rightEnabled = rightEnabled;
	__weak TGProfileViewController *weakController = self.controller;
	data.tapped = ^(NSString *key, UIView *anchor) {
		[weakController performActionNamed:key anchor:anchor];
	};
	return [TGTableRow componentRowWithIdentifier:identifier height:height data:data];
}

@end
