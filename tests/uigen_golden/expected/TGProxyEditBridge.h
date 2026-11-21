#import <Foundation/Foundation.h>
#import "TGProxyEditContent.h"

@protocol TGProxyEditItem <NSObject>

@property (nonatomic, readonly, assign) BOOL checked;
@property (nonatomic, readonly, copy) NSString *detail;
@property (nonatomic, readonly, assign) BOOL focused;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, assign) BOOL numeric;
@property (nonatomic, readonly, copy) NSString *placeholder;
@property (nonatomic, readonly, assign) BOOL secure;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, copy) NSString *value;

@end

@protocol TGProxyEditBridge <NSObject>

- (TGProxyEditContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)screenTitle;
- (BOOL)canSave;
- (NSString *)fieldsFooter;
- (BOOL)showsPasteRow;
- (void)pasteLink;
- (void)save;
- (void)selectItem:(id<TGProxyEditItem>)item;
- (void)changeItem:(id<TGProxyEditItem>)item text:(NSString *)text;

@end
