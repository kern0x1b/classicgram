#import <Foundation/Foundation.h>
#import "TGProxyEditBridge.h"

@class NSDictionary;

@protocol TGProxyEditListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSDictionary *modelsByList, NSError *error))completion;
- (void)changeFieldsModel:(NSDictionary *)model text:(NSString *)text;
- (void)selectTypeModel:(NSDictionary *)model;
- (NSString *)screenTitle;
- (BOOL)canSave;
- (NSString *)fieldsFooter;
- (BOOL)showsPasteRow;
- (void)pasteLink;
- (void)save;

@end

@interface TGProxyEditListItem : NSObject <TGProxyEditItem>

@property (nonatomic, assign) BOOL checked;
@property (nonatomic, copy) NSString *detail;
@property (nonatomic, assign) BOOL focused;
@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, assign) BOOL numeric;
@property (nonatomic, copy) NSString *placeholder;
@property (nonatomic, assign) BOOL secure;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *value;
@property (nonatomic, strong) id model;
@property (nonatomic, assign) NSUInteger listIndex;

@end

@interface TGProxyEditListBridge : NSObject <TGProxyEditBridge>

@property (nonatomic, weak) id<TGProxyEditListHandler> handler;
@property (nonatomic, copy) NSArray *fieldsModels;
@property (nonatomic, copy) NSArray *typeModels;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
