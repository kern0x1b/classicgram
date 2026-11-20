#import <Foundation/Foundation.h>
#import "TGTableSlot.h"

@interface TGPrivacyContactPickerData : NSObject

@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL chosen;

+ (instancetype)dataWithTitle:(NSString *)title chosen:(BOOL)chosen;

@end

@interface TGPrivacyContactPickerData (TGTableSlot) <TGTableSlotData>

@end
