#import "TGStoryMenuViewController.h"
#import "TGStoryMenuScreen.h"
#import "TGStoryListViewController.h"
#import "TGStorySettingsViewController.h"
#import "TGClient+Stories.h"
#import "TGBusinessLocationPickerViewController.h"
#import "TGSnackbar.h"
#import "TGTableRow.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "RootViewController.h"

#import <CoreLocation/CoreLocation.h>

@interface TGStoryMenuViewController () <TGStoryMenuScreenSource>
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
	__block __weak TGStoryMenuViewController *source = nil;
	self = [super initWithBuilder:^{ return TGStoryMenuScreenBuild(source); } style:TGStoryMenuScreenStyle()];
	if (!self)
		return nil;
	source = self;
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self loadCounts];
}

- (void)loadCounts {
	__weak TGStoryMenuViewController *weakSelf = self;
	int64_t chatId = self.chatId;
	[[TGClient shared] archivedStoriesInChat:chatId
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
									  [strongSelf refreshScreen];
								  }];
	[[TGClient shared] profileStoriesInChat:chatId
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
									 [strongSelf refreshScreen];
								 }];
	[[TGClient shared] storyAlbumsInChat:chatId completion:^(NSArray *albums, TDError *error) {
		TGStoryMenuViewController *strongSelf = weakSelf;
		if (strongSelf == nil || error != nil)
			return;
		strongSelf.albumCount = (NSInteger)albums.count;
		[strongSelf refreshScreen];
	}];
}

- (NSString *)screenTitle {
	return self.title;
}

- (NSArray *)libraryRows {
	__weak TGStoryMenuViewController *weakSelf = self;
	return @[
		[TGTableRow disclosureRowWithIdentifier:@"archive"
										  title:TGStr_ChatList_Context_Archive()
										 detail:[NSString stringWithFormat:@"%d", (int)self.archiveTotal]
										 action:^{
											 [weakSelf openArchive];
										 }],
		[TGTableRow disclosureRowWithIdentifier:@"saved"
										  title:TGStr_StoryList_TitleSaved()
										 detail:[NSString stringWithFormat:@"%d", (int)self.profileTotal]
										 action:^{
											 [weakSelf openSaved];
										 }],
		[TGTableRow disclosureRowWithIdentifier:@"albums"
										  title:TGStr_SearchImages_Title()
										 detail:[NSString stringWithFormat:@"%d", (int)self.albumCount]
										 action:^{
											 [weakSelf openAlbums];
										 }],
		[TGTableRow disclosureRowWithIdentifier:@"location"
										  title:TGStr_Stories_SearchByLocation()
										 detail:@""
										 action:^{
											 [weakSelf promptSearchByLocation];
										 }],
	];
}

- (NSArray *)settingsRows {
	__weak TGStoryMenuViewController *weakSelf = self;
	return @[
		[TGTableRow disclosureRowWithIdentifier:@"settings"
										  title:TGStr_Stories_StorySettings()
										 detail:@""
										 action:^{
											 [weakSelf openStorySettings];
										 }],
	];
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
			[TGSnackbar showInView:strongSelf.view
							   text:TGStr_Chat_LocationIsNotAvailable()
							seconds:3
						   onCommit:nil];
			return;
		}
		TGStoryListViewController *list = [[TGStoryListViewController alloc] init];
		list.mode = TGStoryListLocation;
		list.locationCountryCode = placemark.ISOcountryCode;
		list.locationState = placemark.administrativeArea;
		list.locationCity = placemark.locality;
		list.locationStreet = placemark.thoroughfare;
		list.title = placemark.locality;
		[strongSelf.navigationController pushViewController:list animated:YES];
	}];
}

@end
