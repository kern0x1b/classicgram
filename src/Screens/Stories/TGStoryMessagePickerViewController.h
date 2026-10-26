#import <UIKit/UIKit.h>
#import "TGTableScreenController.h"

@interface TGStoryMessagePickerViewController : TGTableScreenController

@property (nonatomic, assign) int64_t chatId;
@property (nonatomic, copy) void (^onPicked)(int64_t messageId);

@end
