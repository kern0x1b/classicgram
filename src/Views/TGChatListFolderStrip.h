#import <UIKit/UIKit.h>

@class TGChatListFolderStrip;

@protocol TGChatListFolderStripDelegate <NSObject>

- (void)folderStrip:(TGChatListFolderStrip *)strip didSelectListId:(NSInteger)listId;
- (void)folderStrip:(TGChatListFolderStrip *)strip didHoldListId:(NSInteger)listId anchor:(CGRect)anchor;

@end

@interface TGChatListFolderStrip : UIView

@property (nonatomic, weak) id<TGChatListFolderStripDelegate> delegate;

- (instancetype)initWithWidth:(CGFloat)width top:(CGFloat)top entries:(NSArray *)entries selectedListId:(NSInteger)selectedListId;

@end
