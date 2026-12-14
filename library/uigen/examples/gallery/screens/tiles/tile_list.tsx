import type { ScreenContract } from "uigen";
import { Screen, Section, FlatList, Component } from "uigen";

export const contract: ScreenContract = {
  content: {tiles: {list: "tile"}},
  tile: {tileId: "number", title: "text"},
  load: {bridge: "loadWithCompletion", failed: {toast: {key: "Toast.CouldNotLoadTiles"}}},
};

export default (
  <Screen title={{key: "TileList.Title"}} tableStyle="plain" fidelity="settings_grouped">
    <Section>
      <FlatList data={dto.tiles} keyExtractor="tileId">
        <Component data={item} height={64} onPress={delegate.openTile} />
      </FlatList>
    </Section>
  </Screen>
);
