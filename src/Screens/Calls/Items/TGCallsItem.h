#import <UIKit/UIKit.h>
#import "TGTableSlot.h"

@interface TGCallsItem : NSObject <TGTableSlotData>

@property (nonatomic, readonly, copy) NSString *nameText;
@property (nonatomic, readonly, strong) UIColor *nameColour;
@property (nonatomic, readonly, copy) NSString *countText;
@property (nonatomic, readonly, copy) NSString *dateText;
@property (nonatomic, readonly, copy) NSString *subtitleText;
@property (nonatomic, readonly, strong) UIImage *arrowImage;
@property (nonatomic, readonly, strong) UIImage *avatarImage;

- (instancetype)initWithNameText:(NSString *)nameText
					  nameColour:(UIColor *)nameColour
					   countText:(NSString *)countText
						dateText:(NSString *)dateText
					subtitleText:(NSString *)subtitleText
					  arrowImage:(UIImage *)arrowImage
					 avatarImage:(UIImage *)avatarImage NS_DESIGNATED_INITIALIZER;

- (instancetype)init NS_UNAVAILABLE;

@end
