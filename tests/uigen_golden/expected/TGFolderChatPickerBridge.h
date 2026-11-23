#import <Foundation/Foundation.h>
#import "TGFolderChatPickerContent.h"

@protocol TGFolderChatPickerItem <NSObject>

@property (nonatomic, readonly, assign) long long chatId;
@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL selected;

@end

@protocol TGFolderChatPickerBridge <NSObject>

- (TGFolderChatPickerContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)pickerTitle;
- (BOOL)isLoadingChats;
- (BOOL)hasMoreChats;
- (void)finishPicking;
- (void)loadMoreChats;
- (void)selectItem:(id<TGFolderChatPickerItem>)item;

@end
