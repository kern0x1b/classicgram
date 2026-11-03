#import "TYTableScreenController.h"
#import "TYNoteEditorBridge.h"

@interface TYNoteEditorController : TYTableScreenController

@property (nonatomic, weak) id<TYNoteEditorBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TYNoteEditorBridge>)bridge;

@end
