#import <UIKit/UIKit.h>

typedef enum {
	TGActionSheetActionTypeGeneric = 0,
	TGActionSheetActionTypeCancel = 1,
	TGActionSheetActionTypeDestructive = 2
} TGActionSheetActionType;

@interface TGActionSheetAction : NSObject

@property (nonatomic, strong) NSString *title;
@property (nonatomic, strong) NSString *action;
@property (nonatomic) TGActionSheetActionType type;
@property (nonatomic, copy) void (^handler)(void);

- (instancetype)initWithTitle:(NSString *)title action:(NSString *)action;
- (instancetype)initWithTitle:(NSString *)title action:(NSString *)action type:(TGActionSheetActionType)type;
+ (instancetype)actionWithTitle:(NSString *)title handler:(void (^)(void))handler;

@end

@interface TGActionSheet : UIActionSheet

- (instancetype)initWithTitle:(NSString *)title actions:(NSArray *)actions actionBlock:(void (^)(id target, NSString *action))actionBlock target:(id)target;

+ (void)confirmDestructiveWithTitle:(NSString *)title destructiveTitle:(NSString *)destructiveTitle fromRect:(CGRect)rect inView:(UIView *)view completion:(void (^)(void))completion cancelled:(void (^)(void))cancelled;
+ (void)confirmDestructiveWithTitle:(NSString *)title destructiveTitle:(NSString *)destructiveTitle fromBarButtonItem:(UIBarButtonItem *)barButtonItem inView:(UIView *)view completion:(void (^)(void))completion cancelled:(void (^)(void))cancelled;
+ (void)presentRetainedSheet:(TGActionSheet *)sheet fromRect:(CGRect)rect inView:(UIView *)view;
+ (void)presentRetainedSheet:(TGActionSheet *)sheet fromBarButtonItem:(UIBarButtonItem *)barButtonItem inView:(UIView *)view;

@end

@interface UIActionSheet (TGPopoverPresentation)

- (void)tg_showFromBarButtonItem:(UIBarButtonItem *)barButtonItem inView:(UIView *)fallbackView;
- (void)tg_showFromRect:(CGRect)rect inView:(UIView *)view;

@end
