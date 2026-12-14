#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (AttachmentPickers)
- (void)mediaPicker:(MPMediaPickerController *)mediaPicker didPickMediaItems:(MPMediaItemCollection *)collection;
- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info;
- (void (^)(TDMessage *_Nullable message, TDError *_Nullable error))mediaSendFailureCompletionWithText:(NSString *)text;
- (void)takePhoto;
- (void)pastePhoto;
- (void)pickMusic;
- (void)pickMedia;
- (void)pickContact;
- (void)sendCurrentLocation;
- (BOOL)startLocationUpdatesRequestingAuthorizationIfNeeded;
- (void)scheduleLocationFetchTimeout;
- (void)cancelLocationFetchTimeout;
- (void)prefetchVenueLocation;
- (void)sendVenueWithCachedLocation:(CLLocation *)fix;
- (void)stopLiveLocationTrackingCleanup;
- (void)stopExpiredLiveLocationTracking;
- (void)refreshLiveLocationTimerState;
- (void)sendPendingPastedImage;
- (void)pickPhotoAlbum;
- (void)sendPickedPhotos:(NSArray *)paths spoiler:(BOOL)spoiler;
- (void)sendAlbumBatch:(NSArray *)paths caption:(NSString *)caption spoiler:(BOOL)spoiler selfDestructSeconds:(NSInteger)selfDestructSeconds replyTo:(int64_t)replyToId options:(NSDictionary *)options;
- (void)stageImageForSending:(UIImage *)image completion:(void (^)(NSString *path))completion;
- (void)presentSendPreviewForImage:(UIImage *)image
						  videoPath:(NSString *)videoPath
					  videoDuration:(NSTimeInterval)videoDuration
						  videoSize:(CGSize)videoSize;
- (void)mediaPickerDidCancel:(MPMediaPickerController *)mediaPicker;
- (void)locationManager:(CLLocationManager *)manager didFailWithError:(NSError *)error;
- (void)locationManager:(CLLocationManager *)manager didChangeAuthorizationStatus:(CLAuthorizationStatus)status;
- (void)peoplePickerNavigationControllerDidCancel:(ABPeoplePickerNavigationController *)picker;
- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker;
- (void)handleAttachPickOfMovie:(NSString *)moviePath image:(UIImage *)image assetURL:(NSURL *)assetURL;
- (void)finishSendingDocumentAtPath:(NSString *)path;
- (void)sendOriginalAssetAsDocumentAtURL:(NSURL *)assetURL fallbackImage:(UIImage *)fallbackImage;
- (void)locationManager:(CLLocationManager *)manager didUpdateLocations:(NSArray *)locations;
- (BOOL)peoplePickerNavigationController:(ABPeoplePickerNavigationController *)picker
	  shouldContinueAfterSelectingPerson:(ABRecordRef)person
								 property:(ABPropertyID)property
							   identifier:(ABMultiValueIdentifier)identifier;

@end
