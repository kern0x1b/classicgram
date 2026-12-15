#import "TGTableCategoryHeaderData.h"
#import "TGSearchRowModel.h"

@interface TGSearchCategoryHeaderData : TGTableCategoryHeaderData

@property (nonatomic, assign) TGSearchClear clear;

+ (instancetype)dataWithTitle:(NSString *)title first:(BOOL)first clear:(TGSearchClear)clear;

@end
