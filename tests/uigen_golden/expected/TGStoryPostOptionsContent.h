#import <Foundation/Foundation.h>

@interface TGStoryPostOptionsContent : NSObject

@property (nonatomic, copy) NSString *areasDetail;
@property (nonatomic, copy) NSString *areasFooter;
@property (nonatomic, copy) NSString *caption;
@property (nonatomic, copy) NSString *chatTitle;
@property (nonatomic, copy) NSString *pageFooter;
@property (nonatomic, copy) NSString *periodDetail;
@property (nonatomic, copy) NSString *periodFooter;
@property (nonatomic, strong) id previewImage;
@property (nonatomic, copy) NSString *privacyDetail;
@property (nonatomic, copy) NSString *privacyExceptDetail;
@property (nonatomic, assign) BOOL showsChat;
@property (nonatomic, assign) BOOL showsPrivacy;
@property (nonatomic, assign) BOOL showsPrivacyExceptions;
@property (nonatomic, assign) BOOL toProfile;

@end
