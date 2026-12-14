#import <UIKit/UIKit.h>

@interface TGAlertView : UIAlertView

@property (nonatomic, assign) BOOL destructive;

- (id)initWithTitle:(NSString *)title message:(NSString *)message cancelButtonTitle:(NSString *)cancelButtonTitle okButtonTitle:(NSString *)okButtonTitle completionBlock:(void (^)(bool okButtonPressed))completionBlock;
- (id)initWithTitle:(NSString *)title message:(NSString *)message cancelButtonTitle:(NSString *)cancelButtonTitle otherButtonTitles:(NSArray *)otherButtonTitles completionBlock:(void (^)(bool okButtonPressed))completionBlock;
- (void)setHandler:(void (^)(void))handler forButtonAtIndex:(NSInteger)buttonIndex;

@end
