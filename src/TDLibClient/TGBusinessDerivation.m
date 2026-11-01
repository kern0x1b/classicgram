#import "TGBusinessDerivation.h"
#import "TGStickerDerivation.h"
#import "TDLib.h"

TDInputFile *TGBusinessStartPageStickerInput(TDSticker *sticker) {
	long long pickedFileId = TGStickerFileId(sticker);
	if (pickedFileId != 0)
		return [[TDInputFileId alloc] initWithIdentifier:(int32_t)pickedFileId];
	NSString *remoteId = sticker.sticker.remote.identifier;
	if (!remoteId.length)
		return nil;
	return [[TDInputFileRemote alloc] initWithIdentifier:remoteId];
}

TDInputBusinessStartPage *TGBusinessStartPageInput(NSString *title, NSString *message, TDSticker *sticker) {
	NSCharacterSet *whitespace = [NSCharacterSet whitespaceAndNewlineCharacterSet];
	NSString *trimmedTitle = [title stringByTrimmingCharactersInSet:whitespace];
	NSString *trimmedMessage = [message stringByTrimmingCharactersInSet:whitespace];
	if (!trimmedTitle.length && !trimmedMessage.length)
		return nil;
	return [[TDInputBusinessStartPage alloc] initWithTitle:trimmedTitle
												   message:trimmedMessage
												   sticker:TGBusinessStartPageStickerInput(sticker)];
}

TDBusinessLocation *TGBusinessLocationInput(NSString *address, double latitude, double longitude, BOOL hasPoint) {
	if (!address.length)
		return nil;
	TDLocation *point = hasPoint ? [[TDLocation alloc] initWithLatitude:latitude longitude:longitude horizontalAccuracy:0] : nil;
	return [[TDBusinessLocation alloc] initWithLocation:point address:address];
}

void TGBusinessLocationContentFromLocation(TDBusinessLocation *location, NSString **addressText, BOOL *hasPoint, double *latitude, double *longitude) {
	*addressText = location.address ?: @"";
	*hasPoint = location.location != nil;
	*latitude = location.location.latitude;
	*longitude = location.location.longitude;
}

void TGBusinessStartPageContentFromPage(TDBusinessStartPage *page, NSString **titleText, NSString **messageText, id *sticker) {
	*titleText = page.title ?: @"";
	*messageText = page.message ?: @"";
	*sticker = page.sticker;
}
