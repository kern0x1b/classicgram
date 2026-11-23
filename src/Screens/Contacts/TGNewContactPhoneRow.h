#import <Foundation/Foundation.h>

@interface TGNewContactPhoneRow : NSObject

@property (nonatomic, copy) NSString *rowId;
@property (nonatomic, assign) NSInteger key;
@property (nonatomic, assign) BOOL editable;
@property (nonatomic, assign) BOOL knownWithPhone;
@property (nonatomic, assign) BOOL knownHidden;
@property (nonatomic, copy) NSString *label;
@property (nonatomic, copy) NSString *text;
@property (nonatomic, assign) BOOL canRemove;

@end
