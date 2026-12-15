#import "TGSearchCategoryHeaderCell.h"
#import "TGSearchChromeDelegate.h"
#import "TGSearchCategoryHeaderData.h"

@implementation TGSearchCategoryHeaderCell {
	TGSearchClear _clear;
}

- (void)configureWithSlotData:(id<TGTableSlotData>)slotData {
	[super configureWithSlotData:slotData];
	_clear = ((TGSearchCategoryHeaderData *)slotData).clear;
}

- (void)actionTapped {
	UIResponder *responder = self.nextResponder;
	while (responder) {
		if ([responder conformsToProtocol:@protocol(TGSearchChromeDelegate)]) {
			[(id<TGSearchChromeDelegate>)responder searchCategoryHeaderDidTapClear:_clear];
			return;
		}
		responder = responder.nextResponder;
	}
}

@end
