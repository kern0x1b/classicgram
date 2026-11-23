#import <Foundation/Foundation.h>
#import "TGProfileAudioPickerContent.h"

@protocol TGProfileAudioPickerItem <NSObject>

@property (nonatomic, readonly, assign) long long position;
@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGProfileAudioPickerBridge <NSObject>

- (TGProfileAudioPickerContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)pickerFooter;
- (void)selectItem:(id<TGProfileAudioPickerItem>)item;

@end
