#import <Foundation/Foundation.h>

@interface TGPrivacyRuleRowModel : NSObject

@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) BOOL value;
@property (nonatomic, assign) BOOL isCheck;
@property (nonatomic, assign) BOOL isDisclosure;
@property (nonatomic, assign) BOOL isSwitch;
@property (nonatomic, assign) BOOL selected;
@property (nonatomic, copy) NSString *key;
@property (nonatomic, copy) NSString *kind;

@end
