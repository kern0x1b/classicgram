#import <Foundation/Foundation.h>

@class TGPrivacyContactPickerItem;

@interface TGPrivacyContactPickerPresenter : NSObject

- (TGPrivacyContactPickerItem *)itemAtRow:(NSInteger)row;
- (void)updateWithContacts:(NSArray *)contacts chosen:(NSArray *)chosen;

@end
