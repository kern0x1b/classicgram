#import <Foundation/Foundation.h>
#import "TGTableSlot.h"

@class TDUser;

@interface TGPrivacyContactPickerData : NSObject

@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL chosen;

+ (instancetype)dataWithTitle:(NSString *)title chosen:(BOOL)chosen;
+ (instancetype)dataFromUser:(TDUser *)user chosen:(NSArray *)chosen;
+ (NSString *)nameOfUser:(TDUser *)user;

@end

@interface TGPrivacyContactPickerData (TGTableSlot) <TGTableSlotData>

@end
