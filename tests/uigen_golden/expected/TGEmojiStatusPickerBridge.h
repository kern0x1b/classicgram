#import <Foundation/Foundation.h>
#import "TGEmojiStatusPickerContent.h"

@protocol TGEmojiStatusPickerItem <NSObject>

@property (nonatomic, readonly, assign) long long identifier;
@property (nonatomic, readonly, strong) id image;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL selected;

@end

@protocol TGEmojiStatusPickerBridge <NSObject>

- (TGEmojiStatusPickerContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)footerText;
- (BOOL)noneSelected;
- (void)confirmClearRecent;
- (void)tapNoStatus;
- (void)selectItem:(id<TGEmojiStatusPickerItem>)item;

@end
