#import "TGSearchCategoryHeaderCell.h"
#import "TGSearchChromeDelegate.h"
#import "TGTableCategoryHeaderData.h"

@implementation TGSearchCategoryHeaderCell {
	NSString *_title;
}

- (void)configureWithSlotData:(id<TGTableSlotData>)slotData {
	[super configureWithSlotData:slotData];
	_title = ((TGTableCategoryHeaderData *)slotData).title;
}

- (void)actionTapped {
	UIResponder *responder = self.nextResponder;
	while (responder) {
		if ([responder conformsToProtocol:@protocol(TGSearchChromeDelegate)]) {
			[(id<TGSearchChromeDelegate>)responder searchCategoryHeaderDidTapClear:_title];
			return;
		}
		responder = responder.nextResponder;
	}
}

@end
