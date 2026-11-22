#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "TGNewContactContent.h"

@protocol TGNewContactItem <NSObject>

@property (nonatomic, readonly, assign) BOOL canRemove;
@property (nonatomic, readonly, assign) BOOL editable;
@property (nonatomic, readonly, assign) NSInteger key;
@property (nonatomic, readonly, assign) BOOL knownHidden;
@property (nonatomic, readonly, assign) BOOL knownWithPhone;
@property (nonatomic, readonly, copy) NSString *label;
@property (nonatomic, readonly, copy) NSString *rowId;
@property (nonatomic, readonly, copy) NSString *text;

@end

@protocol TGNewContactBridge <NSObject>

- (TGNewContactContent *)content;
- (void)loadWithCompletion:(void (^)(NSError *error))completion;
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
- (void)selectItem:(id<TGNewContactItem>)item;
- (void)changeItem:(id<TGNewContactItem>)item text:(NSString *)text;
- (void)focusItem:(id<TGNewContactItem>)item;
- (void)removeItem:(id<TGNewContactItem>)item;

@end
