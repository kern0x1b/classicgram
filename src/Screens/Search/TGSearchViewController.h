#import <UIKit/UIKit.h>
#import "TGTableScreenController.h"

@interface TGSearchViewController : TGTableScreenController
@property (nonatomic, assign) BOOL archiveOnly;
@property (nonatomic, copy) NSString *presetQuery;
@end
