#import <Foundation/Foundation.h>

NSArray *TGEventsAllFilters(void);
NSArray *TGEventsMainCategories(void);
NSArray *TGEventsOtherCategories(void);
BOOL TGEventsCategorySelected(NSArray *selection, NSDictionary *category);
void TGEventsSetCategorySelected(NSMutableArray *selection, NSDictionary *category, BOOL selected);
