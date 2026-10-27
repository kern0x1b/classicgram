#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "TGTableSlot.h"

@interface TGTableFingerprintData : NSObject <TGTableSlotData>

@property (nonatomic, readonly, strong) UIImage *image;
@property (nonatomic, readonly, copy) NSString *caption;
@property (nonatomic, readonly, copy) NSString *fingerprint;

+ (instancetype)dataWithImage:(UIImage *)image caption:(NSString *)caption fingerprint:(NSString *)fingerprint;

@end
