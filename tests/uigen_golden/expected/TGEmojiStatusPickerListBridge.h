#import <Foundation/Foundation.h>
#import "TGEmojiStatusPickerBridge.h"

@class NSDictionary;

@protocol TGEmojiStatusPickerListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(NSDictionary *)model;
- (BOOL)isSelectedModel:(NSDictionary *)model;
- (NSString *)footerText;
- (BOOL)noneSelected;
- (void)confirmClearRecent;
- (void)tapNoStatus;

@end

@interface TGEmojiStatusPickerListItem : NSObject <TGEmojiStatusPickerItem>

@property (nonatomic, assign) BOOL selected;
@property (nonatomic, assign) long long identifier;
@property (nonatomic, strong) id image;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) NSDictionary *model;

@end

@interface TGEmojiStatusPickerListBridge : NSObject <TGEmojiStatusPickerBridge>

@property (nonatomic, weak) id<TGEmojiStatusPickerListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
