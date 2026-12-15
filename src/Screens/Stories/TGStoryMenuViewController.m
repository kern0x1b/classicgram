#import "TGStoryMenuViewController.h"
#import "TGStoryService.h"
#import "TGStoryListViewController.h"
#import "TGStorySettingsViewController.h"
#import "TGClient+Stories.h"
#import "TGBusinessLocationPickerViewController.h"
#import "TGAlertView.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "RootViewController.h"
#import "TGStoryMenuListBridge.h"
#import "TGStoryMenuModels.h"
#import "TGStoryMenuRowModel.h"

#import <CoreLocation/CoreLocation.h>

@interface TGStoryMenuViewController () <TGStoryMenuListHandler>
@property (nonatomic, strong) TGStoryMenuListBridge *list;
@property (nonatomic, assign) NSInteger archiveTotal;
@property (nonatomic, assign) NSInteger profileTotal;
@property (nonatomic, assign) NSInteger albumCount;
@end

@implementation TGStoryMenuViewController

+ (void)pushMenuForChatId:(int64_t)chatId
					title:(NSString *)title
					 from:(UIViewController *)host {
	TGStoryMenuViewController *menu = [[TGStoryMenuViewController alloc] init];
	menu.chatId = chatId;
	menu.title = title;
	if ([RootViewController isSplitLayoutActive] && [RootViewController pushInDetail:menu])
		return;
	if (host.navigationController == nil)
		return;
	[host.navigationController pushViewController:menu animated:YES];
}

- (instancetype)init {
	TGStoryMenuListBridge *list = [[TGStoryMenuListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
	}
	return self;
}

- (void)loadCounts {
	__weak TGStoryMenuViewController *weakSelf = self;
	int64_t chatId = self.chatId;
	[TGStoryService archivedStoriesInChat:chatId
								 fromStoryId:0
									   limit:1
								  completion:^(NSArray *stories, NSInteger total, TDError *error) {
									  (void)stories;
									  TGStoryMenuViewController *strongSelf = weakSelf;
									  if (strongSelf == nil)
										  return;
									  if (error != nil)
										  return;
									  strongSelf.archiveTotal = total;
									  [strongSelf refreshModels];
								  }];
	[TGStoryService profileStoriesInChat:chatId
								fromStoryId:0
									  limit:1
								 completion:^(NSArray *stories, NSArray *pinnedIds, NSInteger total, TDError *error) {
									 (void)stories;
									 (void)pinnedIds;
									 TGStoryMenuViewController *strongSelf = weakSelf;
									 if (strongSelf == nil)
										 return;
									 if (error != nil)
										 return;
									 strongSelf.profileTotal = total;
									 [strongSelf refreshModels];
								 }];
	[TGStoryService storyAlbumsInChat:chatId completion:^(NSArray *albums, TDError *error) {
		TGStoryMenuViewController *strongSelf = weakSelf;
		if (strongSelf == nil || error != nil)
			return;
		strongSelf.albumCount = (NSInteger)albums.count;
		[strongSelf refreshModels];
	}];
}

- (NSString *)screenTitle {
	return self.title;
}

- (NSArray *)builtLibraryModels {
	NSString *archive = [NSString stringWithFormat:@"%d", (int)self.archiveTotal];
	NSString *saved = [NSString stringWithFormat:@"%d", (int)self.profileTotal];
	NSString *albums = [NSString stringWithFormat:@"%d", (int)self.albumCount];
	return @[
		[TGStoryMenuRowModel modelWithIdentifier:@"archive"
										  title:TGStr_ChatList_Context_Archive()
										 detail:archive],
		[TGStoryMenuRowModel modelWithIdentifier:@"saved"
										  title:TGStr_StoryList_TitleSaved()
										 detail:saved],
		[TGStoryMenuRowModel modelWithIdentifier:@"albums"
										  title:TGStr_SearchImages_Title()
										 detail:albums],
		[TGStoryMenuRowModel modelWithIdentifier:@"location"
										  title:TGStr_Stories_SearchByLocation()
										 detail:@""],
	];
}

- (NSArray *)builtSettingsModels {
	return @[
		[TGStoryMenuRowModel modelWithIdentifier:@"settings"
										  title:TGStr_Stories_StorySettings()
										 detail:@""],
	];
}

- (void)loadModelsWithCompletion:(void (^)(TGStoryMenuModels *container, NSError *error))completion {
	[self loadCounts];
	TGStoryMenuModels *container = [[TGStoryMenuModels alloc] init];
	container.library = [self builtLibraryModels];
	container.settings = [self builtSettingsModels];
	completion(container, nil);
}

- (void)refreshModels {
	self.list.libraryModels = [self builtLibraryModels];
	self.list.settingsModels = [self builtSettingsModels];
	[self refreshScreen];
}

- (void)selectLibraryModel:(TGStoryMenuRowModel *)model {
	if ([model.identifier isEqualToString:@"archive"])
		[self openArchive];
	else if ([model.identifier isEqualToString:@"saved"])
		[self openSaved];
	else if ([model.identifier isEqualToString:@"albums"])
		[self openAlbums];
	else if ([model.identifier isEqualToString:@"location"])
		[self promptSearchByLocation];
}

- (void)selectSettingsModel:(TGStoryMenuRowModel *)model {
	(void)model;
	[self openStorySettings];
}

- (void)openArchive {
	[TGStoryListViewController pushMode:TGStoryListArchive
								 chatId:self.chatId
								  title:TGStr_ChatList_Context_Archive()
								   from:self];
}

- (void)openSaved {
	[TGStoryListViewController pushMode:TGStoryListProfile
								 chatId:self.chatId
								  title:TGStr_StoryList_TitleSaved()
								   from:self];
}

- (void)openAlbums {
	[TGStoryListViewController pushMode:TGStoryListAlbums
								 chatId:self.chatId
								  title:TGStr_SearchImages_Title()
								   from:self];
}

- (void)openStorySettings {
	TGStorySettingsViewController *settings = [[TGStorySettingsViewController alloc] init];
	if ([RootViewController isSplitLayoutActive] && [RootViewController pushInDetail:settings])
		return;
	if (self.navigationController == nil)
		return;
	[self.navigationController pushViewController:settings animated:YES];
}

- (void)promptSearchByLocation {
	TGBusinessLocationPickerViewController *picker =
		[[TGBusinessLocationPickerViewController alloc] initWithHasPoint:NO latitude:0 longitude:0];
	__weak TGStoryMenuViewController *weakSelf = self;
	picker.onPicked = ^(double latitude, double longitude) {
		TGStoryMenuViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf resolveLocationSearchAtLatitude:latitude longitude:longitude];
	};
	[self.navigationController pushViewController:picker animated:YES];
}

- (void)resolveLocationSearchAtLatitude:(double)latitude longitude:(double)longitude {
	CLGeocoder *geocoder = [[CLGeocoder alloc] init];
	CLLocation *location = [[CLLocation alloc] initWithLatitude:latitude longitude:longitude];
	__weak TGStoryMenuViewController *weakSelf = self;
	[geocoder reverseGeocodeLocation:location completionHandler:^(NSArray *placemarks, NSError *error) {
		TGStoryMenuViewController *strongSelf = weakSelf;
		if (!strongSelf || strongSelf.navigationController == nil)
			return;
		CLPlacemark *placemark = placemarks.count ? [placemarks objectAtIndex:0] : nil;
		if (error != nil || placemark == nil || !placemark.locality.length) {
			[[[TGAlertView alloc] initWithTitle:TGStr_Error_Story_Location() message:nil delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
			return;
		}
		TGStoryListViewController *list = [[TGStoryListViewController alloc] init];
		list.mode = TGStoryListLocation;
		list.locationCountryCode = placemark.ISOcountryCode;
		if (placemark.administrativeArea != nil)
			list.locationState = placemark.administrativeArea;
		list.locationCity = placemark.locality;
		if (placemark.thoroughfare != nil)
			list.locationStreet = placemark.thoroughfare;
		list.title = placemark.locality;
		[strongSelf.navigationController pushViewController:list animated:YES];
	}];
}

@end
