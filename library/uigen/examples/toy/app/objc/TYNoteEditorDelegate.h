#import <Foundation/Foundation.h>
#import "TYNoteEditorBridge.h"

@interface TYNoteEditorDelegate : NSObject <TYNoteEditorBridge>

@property (nonatomic, copy) NSString *draftTitle;
@property (nonatomic, assign) BOOL draftPinned;
@property (nonatomic, assign) BOOL loadFails;
@property (nonatomic, assign) BOOL saveFails;
@property (nonatomic, copy) NSString *savedTitle;
@property (nonatomic, assign) BOOL savedPinned;
@property (nonatomic, assign) NSInteger saveCount;
@property (nonatomic, assign) NSInteger clearCount;

@end
