#import <Foundation/Foundation.h>

@class TGCallsItem;

@interface TGCallsPresenter : NSObject

- (TGCallsItem *)itemAtRow:(NSInteger)row;
- (void)updateWithGroups:(NSArray *)groups;

@end
