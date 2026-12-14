#import <Foundation/Foundation.h>

@interface TGLoginPhoneContent : NSObject

@property (nonatomic, assign) BOOL busy;
@property (nonatomic, assign) BOOL canNext;
@property (nonatomic, assign) BOOL cancellable;
@property (nonatomic, copy) NSString *countryCode;
@property (nonatomic, copy) NSString *countryName;
@property (nonatomic, copy) NSString *notice;
@property (nonatomic, copy) NSString *phone;
@property (nonatomic, copy) NSString *title;

@end
