#import <Foundation/Foundation.h>

@interface TGBotSearchContent : NSObject

@property (nonatomic, copy) NSString *footerText;
@property (nonatomic, assign) BOOL isSearching;
@property (nonatomic, copy) NSArray *resultRows;

@end
