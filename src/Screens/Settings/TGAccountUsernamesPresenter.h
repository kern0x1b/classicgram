#import <Foundation/Foundation.h>

@class TGAccountUsernamesItem;

@interface TGAccountUsernamesPresenter : NSObject

- (TGAccountUsernamesItem *)activeItemAtRow:(NSInteger)row;
- (TGAccountUsernamesItem *)disabledItemAtRow:(NSInteger)row;

- (void)updateWithActive:(NSArray<NSString *> *)active
				disabled:(NSArray<NSString *> *)disabled
		editableUsername:(NSString *)editableUsername;

@end
