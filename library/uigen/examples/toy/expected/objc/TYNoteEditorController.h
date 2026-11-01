#import "TYTableScreenController.h"
#import "TYNoteEditorBridge.h"

@interface TYNoteEditorController : TYTableScreenController

- (instancetype)initWithBridge:(id<TYNoteEditorBridge>)bridge;

@end
