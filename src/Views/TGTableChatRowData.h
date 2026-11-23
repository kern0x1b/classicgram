#import <UIKit/UIKit.h>
#import "TGTableSlot.h"

typedef NS_ENUM(NSInteger, TGTableChatRowPreviewStyle) {
	TGTableChatRowPreviewSecondary,
	TGTableChatRowPreviewAccent,
	TGTableChatRowPreviewMuted
};

@interface TGTableChatRowData : NSObject <TGTableSlotData>

@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *titleSecond;
@property (nonatomic, copy) NSString *preview;
@property (nonatomic, copy) NSString *date;
@property (nonatomic, copy) NSString *initials;
@property (nonatomic, strong) UIImage *photo;
@property (nonatomic, assign) int64_t colourId;
@property (nonatomic, assign) TGTableChatRowPreviewStyle previewStyle;
@property (nonatomic, assign) BOOL compact;
@property (nonatomic, assign) BOOL group;
@property (nonatomic, assign) BOOL saved;
@property (nonatomic, assign) BOOL checked;
@property (nonatomic, assign) BOOL pinned;
@property (nonatomic, assign) BOOL disclosed;

+ (instancetype)dataWithRow:(TGTableChatRowData *)row;

@end
