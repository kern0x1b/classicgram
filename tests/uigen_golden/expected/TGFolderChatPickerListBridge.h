#import <Foundation/Foundation.h>
#import "TGFolderChatPickerBridge.h"

@class NSDictionary;

@protocol TGFolderChatPickerListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(NSDictionary *)model;
- (BOOL)isSelectedModel:(NSDictionary *)model;
- (NSString *)pickerTitle;
- (BOOL)isLoadingChats;
- (BOOL)hasMoreChats;
- (void)finishPicking;
- (void)loadMoreChats;

@end

@interface TGFolderChatPickerListItem : NSObject <TGFolderChatPickerItem>

@property (nonatomic, assign) BOOL selected;
@property (nonatomic, assign) long long chatId;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) NSDictionary *model;

@end

@interface TGFolderChatPickerListBridge : NSObject <TGFolderChatPickerBridge>

@property (nonatomic, weak) id<TGFolderChatPickerListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
