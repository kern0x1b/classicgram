#import <UIKit/UIKit.h>

@class TGInlineResultItem;

@interface TGInlineQueryResultStrip : UIView

@property (nonatomic, copy) void (^onResultPicked)(TGInlineResultItem *result);

@property (nonatomic, copy) void (^onVisibilityChanged)(BOOL visible);

@property (nonatomic, copy) void (^onButtonPicked)(void);

@property (nonatomic, copy) void (^onNeedsMoreResults)(void);

+ (CGFloat)heightForResultCount:(NSUInteger)count;

- (void)showResults:(NSArray *)results;

- (void)appendResults:(NSArray *)results;

- (void)setButtonText:(NSString *)buttonText;

- (void)clear;

@end
