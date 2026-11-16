#import <Foundation/Foundation.h>

@interface TGBotVerificationContent : NSObject

@property (nonatomic, copy) NSString *botNameText;
@property (nonatomic, copy) NSString *emptyText;
@property (nonatomic, assign) BOOL isChecked;
@property (nonatomic, copy) NSString *organizationName;

@end
