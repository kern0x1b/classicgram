#import <Foundation/Foundation.h>
#import "TGTableSlot.h"

@interface TGCountryPickerRowData : NSObject <TGTableSlotData>

@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, copy) NSString *code;
@property (nonatomic, readonly, assign) BOOL reservesIndex;

+ (instancetype)dataWithTitle:(NSString *)title code:(NSString *)code reservesIndex:(BOOL)reservesIndex;

@end
