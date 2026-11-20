#import <Foundation/Foundation.h>
#import "TGStoryContactPickerContent.h"

@protocol TGStoryContactPickerItem <NSObject>

@property (nonatomic, readonly, assign) long long contactId;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL selected;

@end

@protocol TGStoryContactPickerBridge <NSObject>

- (TGStoryContactPickerContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)pickerTitle;
- (void)cancelPicker;
- (void)donePicker;
- (void)selectItem:(id<TGStoryContactPickerItem>)item;

@end
