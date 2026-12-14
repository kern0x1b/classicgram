#import <UIKit/UIKit.h>

@class TGCallRatingView;

@protocol TGCallRatingViewDelegate <NSObject>

- (void)ratingViewDidSubmit:(TGCallRatingView *)ratingView;
- (void)ratingViewDidSkip:(TGCallRatingView *)ratingView;
- (void)ratingView:(TGCallRatingView *)ratingView commentEditingDidChange:(BOOL)editing;

@end

@interface TGCallRatingView : UIView <UITextFieldDelegate>

@property (nonatomic, weak) id<TGCallRatingViewDelegate> delegate;

@property (nonatomic, readonly) NSInteger stars;
@property (nonatomic, readonly) NSString *comment;
@property (nonatomic, readonly) NSArray *selectedProblems;
@property (nonatomic, readonly) CGFloat commentBottom;

@end
