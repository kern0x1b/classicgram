#import <Foundation/Foundation.h>
#import "TGFolderEditorBridge.h"

@class NSDictionary;

@protocol TGFolderEditorListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (void)selectDeleteRowsModel:(NSDictionary *)model;
- (void)selectDetailRowsModel:(NSDictionary *)model;
- (void)changeDetailRowsModel:(NSDictionary *)model value:(NSInteger)value;
- (void)selectExcludeRowsModel:(NSDictionary *)model;
- (void)removeExcludeRowsModel:(NSDictionary *)model;
- (void)setExcludeRowsModel:(NSDictionary *)model on:(BOOL)on;
- (void)selectIncludeRowsModel:(NSDictionary *)model;
- (void)removeIncludeRowsModel:(NSDictionary *)model;
- (void)setIncludeRowsModel:(NSDictionary *)model on:(BOOL)on;
- (void)selectInviteRowsModel:(NSDictionary *)model;
- (void)removeInviteRowsModel:(NSDictionary *)model;
- (NSString *)screenTitle;
- (BOOL)canSave;
- (BOOL)draftLoaded;
- (BOOL)showsFolderSections;
- (void)nameChanged:(NSString *)value;
- (void)saveDraft;

@end

@interface TGFolderEditorListItem : NSObject <TGFolderEditorItem>

@property (nonatomic, assign) long long chatId;
@property (nonatomic, assign) long long colourId;
@property (nonatomic, strong) id colours;
@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) BOOL enabled;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, assign) BOOL isColour;
@property (nonatomic, assign) BOOL isIcon;
@property (nonatomic, assign) BOOL isName;
@property (nonatomic, assign) BOOL isSwitch;
@property (nonatomic, assign) BOOL removable;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) BOOL value;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGFolderEditorListBridge : NSObject <TGFolderEditorBridge>

@property (nonatomic, weak) id<TGFolderEditorListHandler> handler;
@property (nonatomic, copy) NSArray *deleteRowsModels;
@property (nonatomic, copy) NSArray *detailRowsModels;
@property (nonatomic, copy) NSArray *excludeRowsModels;
@property (nonatomic, copy) NSArray *includeRowsModels;
@property (nonatomic, copy) NSArray *inviteRowsModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
