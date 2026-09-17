import { BaseGameScene } from "./BaseGameScene.js";
import * as oakridgeMap from "../data/maps/oakridge.js";

export class OakridgeScene extends BaseGameScene {
  constructor() {
    super("Oakridge", {
      mapModule: oakridgeMap,
      hasEnemies: true,
      defaultSpawnKey: "fromHouse",
    });
  }
}
