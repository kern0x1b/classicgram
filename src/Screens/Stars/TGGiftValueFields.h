#import <Foundation/Foundation.h>

extern NSString *const TGGiftValueInfoFragmentRowKind;

NSString *TGGiftValueTitle(NSArray *pair);
NSString *TGGiftValueDetail(NSArray *pair);
BOOL TGGiftValueIsFragment(NSArray *pair);
BOOL TGGiftValueIsPlain(NSArray *pair);
