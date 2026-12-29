// Fashion House — closes one of the game's own standing spots on the pavement in front of the shop.
// It lies 15 cm below the pavement, so passers-by who stopped there stood sunk to the ankles.
// The game keeps its position in three places: the spot itself (exterior_-37_0_0_0), a global list of all spots
// (always_loaded_1) and the crowd's lanes (exterior_-10_-1_0_2). Raising the spot (0.9.16) or deleting it (0.9.30) was not enough.
// Now, while the map loads: the spot is moved far below the city (the way the mod Crowd Seat Overlap Fix closes seats)
// and switched off in the global list. In memory only; the game's files are not touched.

module FashionHouse.Street

public class FHStreetService extends ScriptableService {
  private let m_report: String;

  public static func LogReport() -> Void {
    let service = GameInstance.GetScriptableServiceContainer().GetService(n"FashionHouse.Street.FHStreetService") as FHStreetService;
    if IsDefined(service) {
      FTLog(s"[FashionHouse] Street spot:\(service.m_report)");
    };
  }

  private cb func OnLoad() {
    let callbacks = GameInstance.GetCallbackSystem();
    callbacks.RegisterCallback(n"Resource/PostLoad", this, n"OnShopSector")
      .AddTarget(ResourceTarget.Path(r"base\\worlds\\03_night_city\\_compiled\\default\\exterior_-37_0_0_0.streamingsector"));
    callbacks.RegisterCallback(n"Resource/PostLoad", this, n"OnGlobalSector")
      .AddTarget(ResourceTarget.Path(r"base\\worlds\\03_night_city\\_compiled\\default\\always_loaded_1.streamingsector"));
  }

  private static func IsTheSpot(x: Float, y: Float) -> Bool {
    return AbsF(x + 2345.506) < 0.02 && AbsF(y - 15.287) < 0.02;
  }

  private cb func OnShopSector(event: ref<ResourceEvent>) {
    let sector = event.GetResource() as worldStreamingSector;
    if !IsDefined(sector) {
      return;
    };
    let count = sector.GetNodeSetupCount();
    let i = 0;
    while i < count {
      let setup = sector.GetNodeSetup(i);
      if IsDefined(setup) {
        let pos = setup.GetPosition();
        if FHStreetService.IsTheSpot(pos.X, pos.Y) && pos.Z > -1000.0 && IsDefined(setup.GetNode() as worldAISpotNode) {
          setup.SetPosition(Vector4(pos.X, pos.Y, pos.Z - 1500.0, pos.W));
          this.m_report += s" moved (\(i))";
        };
      };
      i += 1;
    };
  }

  private cb func OnGlobalSector(event: ref<ResourceEvent>) {
    let sector = event.GetResource() as worldStreamingSector;
    if !IsDefined(sector) {
      return;
    };
    let count = sector.GetNodeCount();
    let i = 0;
    while i < count {
      let registry = sector.GetNode(i) as worldCommunityRegistryNode;
      if IsDefined(registry) {
        let spots = registry.workspotsPersistentData;
        let total = ArraySize(spots);
        let changed = 0;
        let j = 0;
        while j < total {
          let spot = spots[j];
          if FHStreetService.IsTheSpot(WorldPosition.GetX(spot.worldPosition), WorldPosition.GetY(spot.worldPosition)) {
            spot.isEnabled = false;
            spots[j] = spot;
            changed += 1;
          };
          j += 1;
        };
        if changed > 0 {
          registry.workspotsPersistentData = spots;
        };
        this.m_report += s" list \(total) spots, \(changed) switched off";
      };
      i += 1;
    };
  }
}
