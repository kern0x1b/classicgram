#import "TGTextSizeViewController.h"
#import "TGTextSizeScreen.h"
#import "TGTheme.h"
#import "TGTableRow.h"
#import "TGStrings.h"

@interface TGTextSizeViewController () <TGTextSizeScreenSource>

@end

@implementation TGTextSizeViewController

- (instancetype)init {
	__block __weak TGTextSizeViewController *source = nil;
	self = [super initWithBuilder:^{ return TGTextSizeScreenBuild(source); } style:TGTextSizeScreenStyle()];
	if (!self)
		return nil;
	source = self;
	return self;
}

- (NSArray *)sizeRows {
	__weak typeof(self) weakSelf = self;
	NSArray *sizes = [TGTheme messageFontSizes];
	NSUInteger current = [TGTheme shared].messageFontStep;
	NSMutableArray *rows = [NSMutableArray array];
	for (NSUInteger index = 0; index < sizes.count; index++) {
		NSString *title = [NSString stringWithFormat:@"%.0f %@", [sizes[index] floatValue], TGStr_ChatSettings_TextSizeUnits()];
		TGTableRow *row = [TGTableRow actionRowWithIdentifier:[NSString stringWithFormat:@"size.%lu", (unsigned long)index]
			title:title
			enabled:YES
			action:^{
				[TGTheme shared].messageFontStep = index;
				[weakSelf refreshScreen];
			}];
		row = [row styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:NO];
		row = [row checkedWhen:index == current];
		[rows addObject:row];
	}
	return rows;
}

@end
