#import <UIKit/UIKit.h>

typedef struct {
	BOOL shown;
	BOOL fullWidth;
	CGRect frame;
} TGChatStackStrip;

typedef struct {
	CGSize bounds;
	CGFloat keyboardHeight;
	CGFloat barHeight;
	BOOL hasStickerPanel;
	CGFloat stickerDockHeight;
	BOOL stickerPanelOverKeyboard;
	TGChatStackStrip actionBar;
	TGChatStackStrip composeBanner;
	TGChatStackStrip stickerSuggestions;
	TGChatStackStrip mentionSuggestions;
	TGChatStackStrip inlineQueryStrip;
	CGRect selectionPanel;
	CGRect recordPanel;
} TGChatStackInputs;

typedef struct {
	CGRect inputBar;
	CGRect table;
	CGRect actionBar;
	CGRect composeBanner;
	CGRect stickerSuggestions;
	CGRect mentionSuggestions;
	CGRect inlineQueryStrip;
	CGRect stickerPanel;
	CGRect selectionPanel;
	CGRect recordPanel;
} TGChatStackFrames;

TGChatStackFrames TGChatStackFramesMake(TGChatStackInputs inputs);
