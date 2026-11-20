#import <Foundation/Foundation.h>
#import "TGStoryMessagePickerContent.h"

@protocol TGStoryMessagePickerItem <NSObject>

@property (nonatomic, readonly, assign) long long rowId;
@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGStoryMessagePickerBridge <NSObject>

- (TGStoryMessagePickerContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)chatTitle;
- (void)cancelPicker;
- (void)selectItem:(id<TGStoryMessagePickerItem>)item;

@end
