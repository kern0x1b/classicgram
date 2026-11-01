import type { ScreenBinding } from "uibind";

export const binding: ScreenBinding = {
  session: {botUserId: "int64"},
  state: {total: "int64"},
  converters: {
    TGSimilarBotRowFromUser: {header: "src/Screens/Chat/TGSimilarBotsRows.h", in: ["User"], out: ["row"]},
  },
  methods: {
    loadWithCompletion: {
      steps: [
        {call: "getBotSimilarBots", id: "similar", input: {botUserId: "session.botUserId"}},
        {each: "similar.userIds", call: "getUser", id: "bot", input: {userId: "element"}},
      ],
      map: [
        {from: "similar.totalCount", to: ["state.total"]},
        {each: true, from: "bot", via: "TGSimilarBotRowFromUser", to: ["content.bots"]},
      ],
    },
    countText: {hook: true},
  },
};
