#import <UIKit/UIKit.h>

@class TDPageBlock;
@class TDTextEntity;

@interface TGInstantViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, copy) NSString *url;
@property (nonatomic, copy) NSString *fallbackUrl;
@property (nonatomic, copy) NSArray<TDPageBlock *> *presetBlocks;
@property (nonatomic, copy) NSString *readerTitle;

+ (BOOL)blockIsText:(TDPageBlock *)block;
+ (BOOL)blockIsMedia:(TDPageBlock *)block;
+ (UIFont *)fontForBlock:(TDPageBlock *)block;
+ (UIColor *)colourForBlock:(TDPageBlock *)block;
+ (NSString *)textOfBlock:(TDPageBlock *)block;
+ (CGFloat)textWidthForBlock:(TDPageBlock *)block width:(CGFloat)width;
+ (CGFloat)heightForBlock:(TDPageBlock *)block width:(CGFloat)width;
+ (NSArray<TDTextEntity *> *)styledEntitiesForBlock:(TDPageBlock *)block;

@end
