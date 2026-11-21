#import <Foundation/Foundation.h>
#import "TGForwardPickerContent.h"

@protocol TGForwardPickerItem <NSObject>

@property (nonatomic, readonly, assign) NSInteger height;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, readonly, assign) BOOL isChat;
@property (nonatomic, readonly, assign) BOOL isEmpty;
@property (nonatomic, readonly, strong) id rowData;
@property (nonatomic, readonly, assign) BOOL sectionFirst;
@property (nonatomic, readonly, copy) NSString *sectionKey;
@property (nonatomic, readonly, copy) NSString *sectionTitle;

@end

@protocol TGForwardPickerBridge <NSObject>

- (TGForwardPickerContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
- (NSString *)screenTitle;
- (NSString *)doneTitle;
- (BOOL)canFinish;
- (BOOL)allowsMultiplePicks;
- (NSArray *)modeTitles;
- (NSInteger)modeIndex;
- (NSArray *)sectionIndexTitles;
- (void)cancelPressed;
- (void)donePressed;
- (void)searchChanged:(NSString *)value;
- (void)selectMode:(NSInteger)value;
- (void)selectItem:(id<TGForwardPickerItem>)item;

@end
