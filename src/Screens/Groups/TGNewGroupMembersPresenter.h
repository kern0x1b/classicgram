#import <Foundation/Foundation.h>

@class TGNewGroupMembersItem;

@interface TGNewGroupMembersPresenter : NSObject

- (TGNewGroupMembersItem *)itemAtRow:(NSInteger)row;

- (void)updateWithContacts:(NSArray *)contacts
					titles:(NSArray<NSString *> *)titles
				  selected:(NSArray *)selected;

@end
