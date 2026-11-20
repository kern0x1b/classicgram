#import <Foundation/Foundation.h>
#import "TGFolderEditorContent.h"

@protocol TGFolderEditorItem <NSObject>

@property (nonatomic, readonly, assign) long long chatId;
@property (nonatomic, readonly, assign) long long colourId;
@property (nonatomic, readonly, strong) id colours;
@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, assign) BOOL enabled;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, assign) BOOL isColour;
@property (nonatomic, readonly, assign) BOOL isIcon;
@property (nonatomic, readonly, assign) BOOL isName;
@property (nonatomic, readonly, assign) BOOL isSwitch;
@property (nonatomic, readonly, assign) BOOL removable;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) BOOL value;

@end

@protocol TGFolderEditorBridge <NSObject>

- (TGFolderEditorContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)screenTitle;
- (BOOL)canSave;
- (BOOL)draftLoaded;
- (BOOL)showsFolderSections;
- (void)nameChanged:(NSString *)value;
- (void)saveDraft;
- (void)selectItem:(id<TGFolderEditorItem>)item;
- (void)toggleItem:(id<TGFolderEditorItem>)item on:(BOOL)on;
- (void)changeItem:(id<TGFolderEditorItem>)item value:(NSInteger)value;
- (void)removeItem:(id<TGFolderEditorItem>)item;

@end
