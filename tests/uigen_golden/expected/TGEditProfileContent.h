#import <Foundation/Foundation.h>

@interface TGEditProfileContent : NSObject

@property (nonatomic, copy) NSString *bio;
@property (nonatomic, assign) NSInteger bioLengthMax;
@property (nonatomic, copy) NSString *firstName;
@property (nonatomic, copy) NSString *lastName;
@property (nonatomic, copy) NSString *username;
@property (nonatomic, strong) id usernameHintColour;
@property (nonatomic, copy) NSString *usernameHintText;

@end
