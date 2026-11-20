#import <Foundation/Foundation.h>

@class TDUser;

NSString *TGNewGroupMemberName(TDUser *contact);
BOOL TGNewGroupMemberChosen(TDUser *contact, NSArray *selected);
