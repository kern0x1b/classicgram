#import <Foundation/Foundation.h>
#import "TYNoteEditorContent.h"

@protocol TYNoteEditorBridge <NSObject>

- (TYNoteEditorContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (void)saveNote:(NSString *)titleText pinned:(BOOL)pinned completion:(void (^)(NSError *error))completion;
- (BOOL)deleteRowShownWithTitleText:(NSString *)titleText;
- (void)clearNote;
- (void)setPinned:(BOOL)value;
- (void)setTitleText:(NSString *)value;

@end
