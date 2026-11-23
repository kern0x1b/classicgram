#import <Foundation/Foundation.h>
#import "TGAppLanguageContent.h"

@protocol TGAppLanguageItem <NSObject>

@property (nonatomic, readonly, assign) BOOL checked;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, assign) BOOL removable;
@property (nonatomic, readonly, copy) NSString *subtitle;
@property (nonatomic, readonly, copy) NSString *title;

@end

@protocol TGAppLanguageBridge <NSObject>

- (TGAppLanguageContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (BOOL)showsTranslateButton;
- (void)setShowsTranslateButton:(BOOL)value;
- (void)selectItem:(id<TGAppLanguageItem>)item;
- (void)removeItem:(id<TGAppLanguageItem>)item;

@end
