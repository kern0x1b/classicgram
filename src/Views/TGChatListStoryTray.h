#import <UIKit/UIKit.h>

@class TGChatListStoryTray;

@protocol TGChatListStoryTrayDelegate <NSObject>

- (void)storyTray:(TGChatListStoryTray *)tray didSelectPosterAtIndex:(NSInteger)index;

@end

@interface TGChatListStoryTray : UIView

@property (nonatomic, weak) id<TGChatListStoryTrayDelegate> delegate;

- (instancetype)initWithWidth:(CGFloat)width top:(CGFloat)top posters:(NSArray *)posters photos:(NSArray *)photos;

@end
