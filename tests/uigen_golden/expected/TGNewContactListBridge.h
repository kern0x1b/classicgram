#import <Foundation/Foundation.h>
#import "TGNewContactBridge.h"

@class TGNewContactPhoneRow;

@protocol TGNewContactListHandler <NSObject>

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)selectModel:(TGNewContactPhoneRow *)model;
- (void)changeModel:(TGNewContactPhoneRow *)model text:(NSString *)text;
- (void)focusModel:(TGNewContactPhoneRow *)model;
- (void)removeModel:(TGNewContactPhoneRow *)model;
- (id)photo;
- (NSString *)firstName;
- (NSString *)lastName;
- (NSString *)screenTitle;
- (NSString *)phoneStatus;
- (BOOL)canSave;
- (BOOL)hasOptions;
- (BOOL)showsQRSection;
- (BOOL)showsPhoto;
- (BOOL)hidesPhoto;
- (BOOL)hasSync;
- (BOOL)offersShareException;
- (BOOL)syncToPhone;
- (BOOL)sharePhoneNumber;
- (void)cancelTapped;
- (void)doneTapped;
- (void)photoPicked:(UIImage *)image;
- (void)qrTapped;
- (void)setFirstName:(NSString *)value;
- (void)setLastName:(NSString *)value;
- (void)setSharePhoneNumber:(BOOL)value;
- (void)setSyncToPhone:(BOOL)value;

@end

@interface TGNewContactListItem : NSObject <TGNewContactItem>

@property (nonatomic, assign) BOOL canRemove;
@property (nonatomic, assign) BOOL editable;
@property (nonatomic, assign) NSInteger key;
@property (nonatomic, assign) BOOL knownHidden;
@property (nonatomic, assign) BOOL knownWithPhone;
@property (nonatomic, copy) NSString *label;
@property (nonatomic, copy) NSString *rowId;
@property (nonatomic, copy) NSString *text;
@property (nonatomic, strong) TGNewContactPhoneRow *model;

@end

@interface TGNewContactListBridge : NSObject <TGNewContactBridge>

@property (nonatomic, weak) id<TGNewContactListHandler> handler;
@property (nonatomic, copy) NSArray *models;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;

@end
