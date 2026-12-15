#import <UIKit/UIKit.h>
#import "TGStoryTextController.h"

@class TDFormattedText;

@interface TGStoryTextViewController : TGStoryTextController

- (instancetype)initWithCaption:(TDFormattedText *)caption title:(NSString *)title;

@end
