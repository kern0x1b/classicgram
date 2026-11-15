#import <Foundation/Foundation.h>
#import "UGBarItemsContent.h"

@protocol UGBarItemsBridge <NSObject>

- (UGBarItemsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)addTapped;
- (void)cancelTapped;
- (void)donePicker;
- (void)openMap;

@end
