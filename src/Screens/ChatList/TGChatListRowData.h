#import <UIKit/UIKit.h>
#import "TGTableSlot.h"

@class TDChat;
@class TGChatListViewController;

@interface TGChatListRowData : NSObject <TGTableSlotData>

+ (instancetype)dataWithModel:(TGChatListRowData *)model;

@property (nonatomic, assign) int64_t chatId;
@property (nonatomic, copy) NSString *headerKind;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) BOOL secretTitle;
@property (nonatomic, copy) NSString *dateText;
@property (nonatomic, copy) NSString *dateSuffix;
@property (nonatomic, assign) BOOL dateBold;
@property (nonatomic, copy) NSString *previewText;
@property (nonatomic, assign) BOOL previewAccented;
@property (nonatomic, assign) BOOL previewTyping;
@property (nonatomic, copy) NSString *authorText;
@property (nonatomic, assign) BOOL draft;
@property (nonatomic, assign) NSInteger unread;
@property (nonatomic, assign) BOOL markedUnread;
@property (nonatomic, assign) BOOL mention;
@property (nonatomic, assign) BOOL reaction;
@property (nonatomic, assign) BOOL pinned;
@property (nonatomic, assign) BOOL online;
@property (nonatomic, assign) BOOL outgoing;
@property (nonatomic, assign) BOOL outgoingRead;
@property (nonatomic, assign) BOOL pending;
@property (nonatomic, assign) BOOL failed;
@property (nonatomic, assign) BOOL muted;
@property (nonatomic, assign) BOOL group;
@property (nonatomic, assign) BOOL premium;
@property (nonatomic, copy) NSString *credibilityText;
@property (nonatomic, assign) BOOL credibilityWarning;
@property (nonatomic, copy) NSString *folderTagText;
@property (nonatomic, strong) UIColor *folderTagColour;
@property (nonatomic, strong) UIImage *avatar;
@property (nonatomic, assign) BOOL multiSelecting;
@property (nonatomic, assign) BOOL selected;
@property (nonatomic, strong) TDChat *chat;
@property (nonatomic, copy) NSArray *swipeActions;
@property (nonatomic, weak) TGChatListViewController *controller;

@end
