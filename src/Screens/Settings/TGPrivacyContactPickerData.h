#import <Foundation/Foundation.h>
#import "TGTableSlot.h"

@interface TGPrivacyContactPickerData : NSObject

@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL chosen;

+ (instancetype)dataWithTitle:(NSString *)title chosen:(BOOL)chosen;
+ (instancetype)dataFromUser:(NSDictionary *)user chosen:(NSArray *)chosen;
+ (NSString *)nameOfUser:(NSDictionary *)user;

@end

@interface TGPrivacyContactPickerData (TGTableSlot) <TGTableSlotData>

@end
