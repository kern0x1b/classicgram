#import <Foundation/Foundation.h>
#import "TGPhoneLabelBridge.h"

@interface TGPhoneLabelScreenBridge : NSObject <TGPhoneLabelBridge>

- (instancetype)initWithLabels:(NSArray *)labels selected:(NSString *)selected;

@end
