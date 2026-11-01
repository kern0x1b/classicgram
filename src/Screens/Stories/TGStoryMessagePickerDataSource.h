#import <Foundation/Foundation.h>
#import "TGStoryMessagePickerScreen.h"

@class TGMessagePresentation;

@interface TGStoryMessagePickerDataSource : NSObject <TGStoryMessagePickerScreenSource>

@property (nonatomic, copy) NSString *chatTitle;
@property (nonatomic, strong) NSArray<TGMessagePresentation *> *messages;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, copy) void (^onPick)(int64_t messageId);
@property (nonatomic, copy) void (^onCancel)(void);

@end
