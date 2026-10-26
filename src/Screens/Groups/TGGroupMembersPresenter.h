#import <Foundation/Foundation.h>

@class TGGroupMembersItem;

@interface TGGroupMembersPresenter : NSObject

- (TGGroupMembersItem *)itemAtRow:(NSInteger)row;
- (void)updateWithMembers:(NSArray *)members;

@end
