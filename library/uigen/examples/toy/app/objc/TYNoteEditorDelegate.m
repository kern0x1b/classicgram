#import "TYNoteEditorDelegate.h"
#import "TYNoteEditorContent.h"

@implementation TYNoteEditorDelegate

- (instancetype)init {
    self = [super init];
    if (!self)
        return nil;
    _draftTitle = @"";
    return self;
}

- (TYNoteEditorContent *)content {
    TYNoteEditorContent *content = [TYNoteEditorContent new];
    content.titleText = self.draftTitle;
    content.pinned = self.draftPinned;
    return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
    if (self.loadFails) {
        completion([NSError errorWithDomain:@"TYNoteEditorDelegate" code:1 userInfo:nil]);
        return;
    }
    completion(nil);
}

- (void)saveNote:(NSString *)titleText pinned:(BOOL)pinned completion:(void (^)(NSError *error))completion {
    self.saveCount += 1;
    if (self.saveFails) {
        completion([NSError errorWithDomain:@"TYNoteEditorDelegate" code:2 userInfo:nil]);
        return;
    }
    self.savedTitle = titleText;
    self.savedPinned = pinned;
    self.draftTitle = titleText;
    self.draftPinned = pinned;
    completion(nil);
}

- (BOOL)deleteRowShownWithTitleText:(NSString *)titleText {
    return titleText.length > 0;
}

- (void)clearNote {
    self.clearCount += 1;
    self.draftTitle = @"";
    self.draftPinned = NO;
}

- (void)setPinned:(BOOL)value {
    self.draftPinned = value;
}

- (void)setTitleText:(NSString *)value {
    self.draftTitle = value;
}

@end
