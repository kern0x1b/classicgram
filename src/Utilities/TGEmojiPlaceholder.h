#import <UIKit/UIKit.h>

extern NSString *const TGEmojiKeyAttribute;

NSAttributedString *TGEmojiPlaceholder(NSString *key, UIFont *font, NSDictionary *plain);
NSAttributedString *TGEmojiPlaceholderWithMetrics(NSString *key, CGFloat ascent, CGFloat descent, NSDictionary *plain);
NSUInteger TGEmojiPlaceholdersBuilt(void);
