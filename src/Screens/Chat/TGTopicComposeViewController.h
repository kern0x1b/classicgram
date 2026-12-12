#import <UIKit/UIKit.h>
#import "TGTopicComposeController.h"

@interface TGTopicComposeViewController : TGTopicComposeController

@property (nonatomic, copy) NSArray *colours;
@property (nonatomic, assign) NSInteger selectedColour;
@property (nonatomic, copy) void (^onCreate)(NSString *name, NSInteger colour);

- (instancetype)init;

@end
