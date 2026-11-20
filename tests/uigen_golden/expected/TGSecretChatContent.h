#import <Foundation/Foundation.h>

@interface TGSecretChatContent : NSObject

@property (nonatomic, copy) NSString *autodeleteFooter;
@property (nonatomic, copy) NSString *autodeleteHeader;
@property (nonatomic, copy) NSString *defaultDetail;
@property (nonatomic, copy) NSString *fingerprintCaption;
@property (nonatomic, copy) NSString *fingerprintHash;
@property (nonatomic, strong) id fingerprintImage;
@property (nonatomic, assign) BOOL hasFingerprint;
@property (nonatomic, copy) NSString *openDetail;
@property (nonatomic, copy) NSString *screenTitle;
@property (nonatomic, copy) NSString *stateFooter;
@property (nonatomic, copy) NSString *stateHeader;
@property (nonatomic, copy) NSString *stateText;
@property (nonatomic, copy) NSString *ttlDetail;

@end
