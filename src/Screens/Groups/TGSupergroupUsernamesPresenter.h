#import <Foundation/Foundation.h>

@class TGSupergroupUsernamesItem;

@interface TGSupergroupUsernamesPresenter : NSObject

- (TGSupergroupUsernamesItem *)activeItemAtRow:(NSInteger)row;
- (TGSupergroupUsernamesItem *)disabledItemAtRow:(NSInteger)row;

- (void)updateWithActive:(NSArray<NSString *> *)active
				disabled:(NSArray<NSString *> *)disabled
		editableUsername:(NSString *)editableUsername;

@end
