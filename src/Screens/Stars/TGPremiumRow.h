#import <Foundation/Foundation.h>

@interface TGPremiumRow : NSObject

@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) BOOL isLoading;
@property (nonatomic, assign) BOOL isPlainValue;
@property (nonatomic, assign) BOOL isActionValue;
@property (nonatomic, assign) BOOL isDisabledSubtitle;
@property (nonatomic, assign) BOOL isActionSubtitle;
@property (nonatomic, assign) BOOL isDisclosure;
@property (nonatomic, copy) NSString *action;
@property (nonatomic, strong) id payload;

@end
