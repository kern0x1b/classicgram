export const tokens = {
  bubbleOut: "#D3FBB1",
  bubbleIn: "#FBFBFB",
  bubbleBorder: "rgba(1, 41, 104, 0.204)",
  bubbleOutOverride: {token: "bubbleOut", overridable: true},
};
export const styles = StyleSheet.create({
  bubble: {borderRadius: 10, borderColor: tokens.bubbleBorder, backgroundColor: tokens.bubbleIn},
  bubbleOutgoing: {backgroundColor: tokens.bubbleOutOverride},
  tailOutgoing: {width: 6, height: 10, backgroundColor: tokens.bubbleOutOverride},
});
