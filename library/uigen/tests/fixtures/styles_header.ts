export const tokens = {
  plateText: "#FFFFFF",
  plateShadowDone: "rgba(4, 38, 81, 0.3)",
  plateShadowPlain: "rgba(14, 40, 77, 0.4)",
};
export const styles = StyleSheet.create({
  plate: {
    height: 30, paddingHorizontal: 7,
    backgroundImage: "HeaderButton", capLeft: 6,
    pressed: {backgroundImage: "HeaderButton_Pressed"},
  },
  plateDone: {
    backgroundImage: "HeaderButton_Blue", capLeft: "50%",
    pressed: {backgroundImage: "HeaderButton_Blue_Pressed"},
  },
  plateTitle: {
    color: tokens.plateText, fontSize: 12, fontWeight: "bold",
    textShadowColor: tokens.plateShadowPlain, textShadowOffset: {width: 0, height: -1},
    "@2x": {top: -1},
  },
  plateTitleDone: {textShadowColor: tokens.plateShadowDone},
});
