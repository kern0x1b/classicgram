#import <UIKit/UIKit.h>

@class TDPageBlock;
@class TGInstantViewItem;

@interface TGInstantViewPageRow : NSObject

@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, assign) NSInteger height;
@property (nonatomic, strong) TGInstantViewItem *view;
@property (nonatomic, strong) UIImage *photo;
@property (nonatomic, strong) TDPageBlock *source;

@end
