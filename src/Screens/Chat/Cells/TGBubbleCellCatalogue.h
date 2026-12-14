#import <Foundation/Foundation.h>
#import "TGBubbleReuseIdentifier.h"

@interface TGBubbleCellCatalogue : NSObject

+ (Class)cellClassForKind:(TGBubbleCellKind)kind;

@end
