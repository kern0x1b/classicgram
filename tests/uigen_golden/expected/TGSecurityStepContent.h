#import <Foundation/Foundation.h>

@interface TGSecurityStepContent : NSObject

@property (nonatomic, copy) NSString *actionTitle;
@property (nonatomic, assign) BOOL busy;
@property (nonatomic, assign) BOOL email;
@property (nonatomic, copy) NSString *enteredText;
@property (nonatomic, copy) NSString *footerText;
@property (nonatomic, assign) BOOL hasCancel;
@property (nonatomic, assign) BOOL hasSkip;
@property (nonatomic, assign) BOOL numeric;
@property (nonatomic, copy) NSString *placeholder;
@property (nonatomic, assign) BOOL secure;
@property (nonatomic, copy) NSString *skipTitle;
@property (nonatomic, copy) NSString *stepCaption;
@property (nonatomic, copy) NSString *stepTitle;

@end
