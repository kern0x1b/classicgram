#import <Foundation/Foundation.h>
#import "TGPhoneLabelContent.h"

@protocol TGPhoneLabelItem <NSObject>

@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL selected;

@end

@protocol TGPhoneLabelBridge <NSObject>

- (TGPhoneLabelContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;

@end
