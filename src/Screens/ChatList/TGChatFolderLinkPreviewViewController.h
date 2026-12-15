#import "TGChatFolderLinkPreviewController.h"

@interface TGChatFolderLinkPreviewViewController : TGChatFolderLinkPreviewController

@property (nonatomic, copy) NSString *inviteLink;
@property (nonatomic, copy) NSString *folderTitle;
@property (nonatomic, assign) NSInteger folderId;
@property (nonatomic, strong) NSArray *missingChatIds;
@property (nonatomic, strong) NSArray *addedChatIds;

+ (void)presentForInviteLink:(NSString *)link
	fromNavigationController:(UINavigationController *)navigationController;

@end
