#import <Foundation/Foundation.h>
#import "TGTableSlot.h"

@interface TGNewGroupMemberData : NSObject <TGTableSlotData>

@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL selected;

+ (instancetype)dataWithTitle:(NSString *)title selected:(BOOL)selected;

@end
