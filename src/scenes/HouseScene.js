import { BaseGameScene } from "./BaseGameScene.js";
import * as houseMap from "../data/maps/house.js";

export class HouseScene extends BaseGameScene {
  constructor() {
    super("House", {
      mapModule: houseMap,
      hasEnemies: false,
      defaultSpawnKey: "bedroom",
    });
  }
}
