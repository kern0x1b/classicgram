#import <Foundation/Foundation.h>
#import "TGForwardPickerScreen.h"

@class TGForwardPicker;

@interface TGForwardPickerDataSource : NSObject <TGForwardPickerScreenSource>

@property (nonatomic, weak) TGForwardPicker *controller;
@property (nonatomic, assign, readonly) NSInteger mode;

- (void)loadSources;
- (void)reloadRows;
- (void)selectMode:(NSInteger)mode;

@end
