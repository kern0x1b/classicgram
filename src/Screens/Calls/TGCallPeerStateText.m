#import "TGCallPeerStateText.h"
#import "TGLocalization.h"
#import "TGStrings.h"

NSString *TGCallPeerStateSuffix(BOOL audioMuted, BOOL videoPaused, BOOL videoCall) {
	BOOL cameraOff = videoCall && videoPaused;
	if (audioMuted && cameraOff)
		return TGStr_Call_PeerMicrophoneAndCameraOff();
	if (audioMuted)
		return TGStr_Call_PeerMicrophoneOff();
	if (cameraOff)
		return TGStr_Call_PeerCameraOff();
	return nil;
}
