#import <UIKit/UIKit.h>

@interface UGChip : NSObject

+ (instancetype)chipWithTitle:(NSString *)title image:(UIImage *)image selected:(BOOL)selected;

@property (nonatomic, copy, readonly) NSString *title;
@property (nonatomic, strong, readonly) UIImage *image;
@property (nonatomic, assign, readonly) BOOL selected;

@end

@interface UGChipsStrip : UIScrollView

@property (nonatomic, copy) NSArray *chips;
@property (nonatomic, copy) void (^action)(NSInteger index);

@end
