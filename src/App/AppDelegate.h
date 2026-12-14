#import <UIKit/UIKit.h>
#import "TGPerfLogging.h"

@class TGAppCoordinator;
void TGRedirectLogToFile(void);
void TGMemMark(NSString *tag);

@interface AppDelegate : UIResponder <UIApplicationDelegate, UIAlertViewDelegate>

@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) TGAppCoordinator *appCoordinator;

@property (nonatomic, strong) NSOperationQueue *syncData;

@property (nonatomic, strong) NSString *smallPhotoCache;
@property (nonatomic, strong) NSString *peerPhotoCache;
@property (nonatomic, strong) NSString *imagesCache;
@property (nonatomic, strong) NSString *filesCache;
@property (nonatomic, strong) NSString *thumbDocCache;

@property (nonatomic, copy) NSString *pendingBotStartLink;
@property (nonatomic, strong) NSDate *lastHarnessCommandDate;
@property (nonatomic, copy) NSString *pendingLanguagePackId;
@property (nonatomic, copy) NSString *pendingInviteLink;
@property (nonatomic, strong) NSString *token;
@property (nonatomic, assign) BOOL showNotifications;
@property (nonatomic, assign) BOOL deferredUIBuild;
@property (nonatomic, assign) FILE *log;


@end
