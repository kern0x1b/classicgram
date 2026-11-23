#import <Foundation/Foundation.h>
#import "TGChatEventsSpamContent.h"

@protocol TGChatEventsSpamItem <NSObject>

@property (nonatomic, readonly, assign) BOOL plain;
@property (nonatomic, readonly, assign) BOOL reportable;
@property (nonatomic, readonly, assign) NSInteger rowId;
@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL selected;

@end

@protocol TGChatEventsSpamBridge <NSObject>

- (TGChatEventsSpamContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (BOOL)canReport;
- (void)reportPressed;
- (void)selectItem:(id<TGChatEventsSpamItem>)item;

@end
