#import <Foundation/Foundation.h>
#import "TGSavedMessagesTagsContent.h"

@protocol TGSavedMessagesTagsItem <NSObject>

@property (nonatomic, readonly, copy) NSString *badge;
@property (nonatomic, readonly, copy) NSString *glyph;
@property (nonatomic, readonly, strong) id glyphImage;
@property (nonatomic, readonly, copy) NSString *key;
@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGSavedMessagesTagsBridge <NSObject>

- (TGSavedMessagesTagsContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)screenTitle;
- (BOOL)isLoading;
- (void)reloadTags;
- (void)selectItem:(id<TGSavedMessagesTagsItem>)item;

@end
