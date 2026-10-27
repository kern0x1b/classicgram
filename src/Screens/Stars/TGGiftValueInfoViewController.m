#import "TGGiftValueInfoViewController.h"
#import "TGGiftValueInfoScreen.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTableRow.h"
#import "TGWebViewController.h"

NSString *const TGGiftValueInfoFragmentRowKind = @"fragment";

@interface TGGiftValueInfoViewController () <TGGiftValueInfoScreenSource>
@property (nonatomic, copy) NSArray *rows;
@property (nonatomic, copy) NSString *fragmentUrl;
@end

@implementation TGGiftValueInfoViewController

- (instancetype)initWithRows:(NSArray *)rows fragmentUrl:(NSString *)fragmentUrl {
	__block __weak TGGiftValueInfoViewController *source = nil;
	self = [super initWithBuilder:^{ return TGGiftValueInfoScreenBuild(source); } style:TGGiftValueInfoScreenStyle()];
	if (self) {
		source = self;
		_rows = [rows copy];
		_fragmentUrl = [fragmentUrl copy];
	}
	return self;
}

- (NSArray *)valueRows {
	NSMutableArray *result = [NSMutableArray array];
	NSInteger index = 0;
	for (NSArray *pair in self.rows) {
		NSString *identifier = [NSString stringWithFormat:@"value_%ld", (long)index];
		index++;
		NSString *title = pair.firstObject ?: @"";
		if (pair.count > 2 && [pair[2] isEqualToString:TGGiftValueInfoFragmentRowKind]) {
			__weak typeof(self) weakSelf = self;
			[result addObject:[TGTableRow linkRowWithIdentifier:identifier title:title tone:TGTableRowToneAccent action:^{
				TGGiftValueInfoViewController *strongSelf = weakSelf;
				if (strongSelf.fragmentUrl.length)
					[TGWebViewController openURLString:strongSelf.fragmentUrl fromViewController:strongSelf];
			}]];
			continue;
		}
		NSString *detail = pair.count > 1 ? pair[1] : @"";
		[result addObject:[TGTableRow valueRowWithIdentifier:identifier title:title detail:detail copyable:NO]];
	}
	return result;
}

@end
