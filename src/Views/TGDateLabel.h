#import <UIKit/UIKit.h>

@interface TGDateLabel : UILabel

@property (nonatomic, strong) NSString *dateText;

@property (nonatomic, strong) UIFont *dateFont;
@property (nonatomic, strong) UIFont *dateTextFont;
@property (nonatomic, strong) UIFont *dateLabelFont;

@property (nonatomic) float amWidth;
@property (nonatomic) float pmWidth;
@property (nonatomic) float dstOffset;

- (CGSize)measureTextSize;

@end
