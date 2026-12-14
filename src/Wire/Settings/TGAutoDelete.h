#import <Foundation/Foundation.h>

@interface TGAutoDelete : NSObject

+ (NSArray *)autoDeleteLadder;

+ (NSString *)autoDeleteTitleForSeconds:(NSInteger)seconds;

@end
