#ifndef TG_DEMO_MANIFEST_H
#define TG_DEMO_MANIFEST_H

#include <stdbool.h>

typedef struct {
    long long chat_id;
    long long messages;
    long long unread;
    long long read_message_id;
    long long last_message_id;
    long long pinned_message_id;
    long long members;
    bool archived;
    bool folder;
    bool pinned;
} TGDemoManifestChat;

typedef struct {
    long long topic_id;
    long long messages;
} TGDemoManifestSavedTopic;
