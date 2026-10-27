#import "TGChatListLayoutViewController.h"
#import "TGChatListLayoutScreen.h"
#import "TGPreferenceFlags.h"
#import "TGTableRow.h"

@interface TGChatListLayoutViewController () <TGChatListLayoutScreenSource>

@end

@implementation TGChatListLayoutViewController

- (instancetype)init {
	__block __weak TGChatListLayoutViewController *source = nil;
	self = [super initWithBuilder:^{ return TGChatListLayoutScreenBuild(source); } style:TGChatListLayoutScreenStyle()];
	if (!self)
		return nil;
	source = self;
	return self;
}

- (NSArray *)layoutRows {
	__weak typeof(self) weakSelf = self;
	NSArray *layouts = [TGPreferenceFlags chatListLayouts];
	NSArray *titles = [TGPreferenceFlags chatListLayoutTitles];
	NSString *current = [TGPreferenceFlags chatListLayout];
	NSMutableArray *rows = [NSMutableArray array];
	for (NSUInteger index = 0; index < layouts.count && index < titles.count; index++) {
		NSString *layout = layouts[index];
		TGTableRow *row = [TGTableRow actionRowWithIdentifier:[NSString stringWithFormat:@"layout.%@", layout]
			title:titles[index]
			enabled:YES
			action:^{
				[TGPreferenceFlags setChatListLayout:layout];
				[weakSelf refreshScreen];
			}];
		row = [row styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:NO];
		row = [row checkedWhen:[layout isEqualToString:current]];
		[rows addObject:row];
	}
	return rows;
}

@end
