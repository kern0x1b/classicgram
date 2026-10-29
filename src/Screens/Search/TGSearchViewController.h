#import <UIKit/UIKit.h>
#import "TGSearchScreenController.h"

@interface TGSearchViewController : TGSearchScreenController
@property (nonatomic, assign) BOOL archiveOnly;
@property (nonatomic, copy) NSString *presetQuery;
@end
