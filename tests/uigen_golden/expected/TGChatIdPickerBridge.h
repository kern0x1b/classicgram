#import <Foundation/Foundation.h>
#import "TGChatIdPickerContent.h"

@protocol TGChatIdPickerItem <NSObject>

@property (nonatomic, readonly, assign) long long chatId;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL selected;

@end

@protocol TGChatIdPickerBridge <NSObject>

- (TGChatIdPickerContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)pickerTitle;
- (NSString *)promptText;
- (NSString *)confirmButtonTitle;
- (BOOL)showsConfirm;
- (BOOL)canConfirm;
- (void)confirm;
- (void)selectItem:(id<TGChatIdPickerItem>)item;

@end
