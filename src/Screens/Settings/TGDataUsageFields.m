#import "TGDataUsageFields.h"
#import "TGByteFormat.h"

NSString *TGDataUsageBytes(long long bytes) {
	return TGUsageFormatBytes(bytes);
}
