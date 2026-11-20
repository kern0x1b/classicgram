#import <UIKit/UIKit.h>
#import "TGTableSlot.h"

@class TGPollOptionRow;

@interface TGPollOptionCell : UITableViewCell <TGTableSlotCell, UITextFieldDelegate>

@property (nonatomic, strong) UITextField *textField;
@property (nonatomic, strong) UIImageView *checkView;

@end
