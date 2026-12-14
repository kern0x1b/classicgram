#import <Foundation/Foundation.h>
#import "TGSearchRowModel.h"

@protocol TGSearchChromeDelegate <NSObject>

- (void)searchCategoryHeaderDidTapClear:(TGSearchClear)clear;

@end
