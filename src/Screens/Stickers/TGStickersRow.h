#import <Foundation/Foundation.h>

@interface TGStickersRow : NSObject

@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) BOOL value;
@property (nonatomic, assign) BOOL isSwitch;
@property (nonatomic, assign) BOOL isDisclosure;
@property (nonatomic, strong) id data;
@property (nonatomic, strong) id payload;

@end
