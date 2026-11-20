#import <Foundation/Foundation.h>
#import "TGChatIdPickerBridge.h"

@class NSDictionary;

@protocol TGChatIdPickerListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(NSDictionary *)model;
- (BOOL)isSelectedModel:(NSDictionary *)model;
- (NSString *)pickerTitle;
- (NSString *)promptText;
- (NSString *)confirmButtonTitle;
- (BOOL)showsConfirm;
- (BOOL)canConfirm;
- (void)confirm;

@end

@interface TGChatIdPickerListItem : NSObject <TGChatIdPickerItem>

@property (nonatomic, assign) BOOL selected;
@property (nonatomic, assign) long long chatId;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) NSDictionary *model;

@end

@interface TGChatIdPickerListBridge : NSObject <TGChatIdPickerBridge>

@property (nonatomic, weak) id<TGChatIdPickerListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
