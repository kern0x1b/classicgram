#import <Foundation/Foundation.h>
#import "TGProfileDetailItem.h"

@interface TGProfileDetailItemBuilder : NSObject

+ (TGProfileDetailItem *)itemFromPair:(NSArray *)pair isSongPlaying:(BOOL)isSongPlaying;

@end
