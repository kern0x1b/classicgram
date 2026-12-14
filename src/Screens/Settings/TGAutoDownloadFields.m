#import "TGAutoDownloadFields.h"
#import "TGAutoDownloadPresets.h"

static TDNetworkTypeKind TGAutoDownloadModelKind(id model) {
	return [model isKindOfClass:[NSNumber class]] ? (TDNetworkTypeKind)[model integerValue] : TDNetworkTypeKindUnknown;
}

NSString *TGAutoDownloadNetworkKind(id kind) {
	return TGAutoDownloadNetworkNameForKind(TGAutoDownloadModelKind(kind));
}

NSString *TGAutoDownloadNetworkTitle(id kind) {
	return [TGAutoDownloadPresets titleForNetwork:TGAutoDownloadModelKind(kind)];
}

NSString *TGAutoDownloadNetworkDetail(id kind) {
	TDNetworkTypeKind networkKind = TGAutoDownloadModelKind(kind);
	if (networkKind == TDNetworkTypeKindUnknown)
		return nil;
	return [TGAutoDownloadPresets detailForNetwork:networkKind];
}
