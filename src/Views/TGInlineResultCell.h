#import <UIKit/UIKit.h>

@class TGInlineResultItem;

@interface TGInlineResultCell : UITableViewCell

+ (NSString *)reuseIdentifier;

- (id)initWithReuseIdentifier:(NSString *)reuseIdentifier;

- (void)configureWithItem:(TGInlineResultItem *)item;

- (void)configureAsButtonWithText:(NSString *)text;

@end
