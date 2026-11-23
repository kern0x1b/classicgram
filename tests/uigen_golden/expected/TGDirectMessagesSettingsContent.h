#import <Foundation/Foundation.h>

@interface TGDirectMessagesSettingsContent : NSObject

@property (nonatomic, assign) BOOL hasDetailSection;
@property (nonatomic, assign) BOOL hasTopicsChat;
@property (nonatomic, assign) BOOL isEnabled;
@property (nonatomic, copy) NSString *priceFooterText;
@property (nonatomic, copy) NSString *priceRowDetailText;
@property (nonatomic, copy) NSString *screenTitle;
@property (nonatomic, copy) NSString *starCountText;

@end
