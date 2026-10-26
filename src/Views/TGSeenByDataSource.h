#import <Foundation/Foundation.h>
#import "TGSeenByScreen.h"

@interface TGSeenByDataSource : NSObject <TGSeenByScreenSource>

@property (nonatomic, strong) NSArray *viewers;
@property (nonatomic, copy) NSString *unavailableReason;
@property (nonatomic, assign) BOOL loaded;

@end
