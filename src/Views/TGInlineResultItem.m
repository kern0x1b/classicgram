#import "TGInlineResultItem.h"
#import "TGStickerDerivation.h"

static NSNumber *TGInlineFileId(TDFile *file) {
	return file ? @(file.identifier) : nil;
}

static NSNumber *TGInlineStickerPreviewFileId(TDSticker *sticker) {
	int64_t fileId = TGStickerPreviewFileId(sticker);
	return fileId > 0 ? @(fileId) : nil;
}

static NSNumber *TGInlinePhotoFileId(TDPhoto *photo) {
	return TGInlineFileId(photo.sizes.lastObject.photo);
}

static NSNumber *TGInlineThumbnailFileId(TDThumbnail *thumbnail) {
	return TGInlineFileId(thumbnail.file);
}

static NSString *TGInlineContactName(TDContact *contact) {
	NSString *first = contact.firstName;
	NSString *last = contact.lastName;
	if (first.length && last.length)
		return [NSString stringWithFormat:@"%@ %@", first, last];
	return first.length ? first : last;
}

@interface TGInlineResultItem ()

@property (nonatomic, readwrite, copy, nullable) NSString *identifier;
@property (nonatomic, readwrite, copy, nullable) NSString *title;
@property (nonatomic, readwrite, copy, nullable) NSString *detail;
@property (nonatomic, readwrite) TDInlineQueryResultKind kind;
@property (nonatomic, readwrite, strong, nullable) NSNumber *thumbnailFileId;
@property (nonatomic, readwrite, strong, nullable) NSNumber *fileId;

@end

@implementation TGInlineResultItem

+ (nullable instancetype)itemForResult:(TDInlineQueryResult *)result {
	if (!result)
		return nil;

	TGInlineResultItem *item = [[self alloc] init];
	item.kind = result.kind;
	switch (result.kind) {
		case TDInlineQueryResultKindInlineQueryResultArticle: {
			TDInlineQueryResultArticle *article = (TDInlineQueryResultArticle *)result;
			item.identifier = article.identifier;
			item.title = article.title;
			item.detail = article.descriptionValue;
			item.thumbnailFileId = TGInlineThumbnailFileId(article.thumbnail);
			break;
		}
		case TDInlineQueryResultKindInlineQueryResultPhoto: {
			TDInlineQueryResultPhoto *photo = (TDInlineQueryResultPhoto *)result;
			item.identifier = photo.identifier;
			item.title = photo.title;
			item.detail = photo.descriptionValue;
			item.fileId = TGInlinePhotoFileId(photo.photo);
			item.thumbnailFileId = item.fileId;
			break;
		}
		case TDInlineQueryResultKindInlineQueryResultSticker: {
			TDInlineQueryResultSticker *sticker = (TDInlineQueryResultSticker *)result;
			item.identifier = sticker.identifier;
			item.title = sticker.sticker.emoji;
			item.fileId = TGInlineFileId(sticker.sticker.sticker);
			item.thumbnailFileId = TGInlineStickerPreviewFileId(sticker.sticker);
			break;
		}
		case TDInlineQueryResultKindInlineQueryResultAnimation: {
			TDInlineQueryResultAnimation *animation = (TDInlineQueryResultAnimation *)result;
			item.identifier = animation.identifier;
			item.title = animation.title;
			item.fileId = TGInlineFileId(animation.animation.animation);
			item.thumbnailFileId = TGInlineThumbnailFileId(animation.animation.thumbnail);
			break;
		}
		case TDInlineQueryResultKindInlineQueryResultVideo: {
			TDInlineQueryResultVideo *video = (TDInlineQueryResultVideo *)result;
			item.identifier = video.identifier;
			item.title = video.title;
			item.detail = video.descriptionValue;
			item.fileId = TGInlineFileId(video.video.video);
			item.thumbnailFileId = TGInlineThumbnailFileId(video.video.thumbnail);
			break;
		}
		case TDInlineQueryResultKindInlineQueryResultAudio: {
			TDInlineQueryResultAudio *audio = (TDInlineQueryResultAudio *)result;
			item.identifier = audio.identifier;
			item.title = audio.audio.title;
			item.detail = audio.audio.performer;
			item.fileId = TGInlineFileId(audio.audio.audio);
			break;
		}
		case TDInlineQueryResultKindInlineQueryResultVoiceNote: {
			TDInlineQueryResultVoiceNote *voice = (TDInlineQueryResultVoiceNote *)result;
			item.identifier = voice.identifier;
			item.title = voice.title;
			item.fileId = TGInlineFileId(voice.voiceNote.voice);
			break;
		}
		case TDInlineQueryResultKindInlineQueryResultDocument: {
			TDInlineQueryResultDocument *document = (TDInlineQueryResultDocument *)result;
			item.identifier = document.identifier;
			item.title = document.title;
			item.detail = document.descriptionValue;
			item.fileId = TGInlineFileId(document.document.document);
			item.thumbnailFileId = TGInlineThumbnailFileId(document.document.thumbnail);
			break;
		}
		case TDInlineQueryResultKindInlineQueryResultLocation: {
			TDInlineQueryResultLocation *location = (TDInlineQueryResultLocation *)result;
			item.identifier = location.identifier;
			item.title = location.title;
			item.thumbnailFileId = TGInlineThumbnailFileId(location.thumbnail);
			break;
		}
		case TDInlineQueryResultKindInlineQueryResultVenue: {
			TDInlineQueryResultVenue *venue = (TDInlineQueryResultVenue *)result;
			item.identifier = venue.identifier;
			item.title = venue.venue.title;
			item.detail = venue.venue.address;
			item.thumbnailFileId = TGInlineThumbnailFileId(venue.thumbnail);
			break;
		}
		case TDInlineQueryResultKindInlineQueryResultContact: {
			TDInlineQueryResultContact *contact = (TDInlineQueryResultContact *)result;
			item.identifier = contact.identifier;
			item.title = TGInlineContactName(contact.contact);
			item.detail = contact.contact.phoneNumber;
			item.thumbnailFileId = TGInlineThumbnailFileId(contact.thumbnail);
			break;
		}
		case TDInlineQueryResultKindInlineQueryResultGame: {
			TDInlineQueryResultGame *game = (TDInlineQueryResultGame *)result;
			item.identifier = game.identifier;
			item.title = game.game.title;
			item.detail = game.game.descriptionValue;
			item.thumbnailFileId = TGInlinePhotoFileId(game.game.photo);
			break;
		}
		case TDInlineQueryResultKindUnknown:
			return nil;
	}
	return item;
}

+ (NSArray<TGInlineResultItem *> *)itemsForResults:(NSArray<TDInlineQueryResult *> *)results {
	NSMutableArray<TGInlineResultItem *> *items = [NSMutableArray array];
	for (TDInlineQueryResult *result in results) {
		TGInlineResultItem *item = [self itemForResult:result];
		if (item)
			[items addObject:item];
	}
	return items;
}

@end
