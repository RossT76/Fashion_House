// Fashion House — Option B: Separate Temporary Fitting Room Preview Mannequin + Free Camera
// Keeps all 4 live window mannequins 100% untouched until Apply, never teleports V, and leaves the normal wardrobe untouched.

module FashionHouse.Preview
import EquipmentEx.*
import FashionHouse.Storage.*
import FashionHouse.Mannequins.*

public class FHPreviewCameraCallback extends DelayCallback {
  public let m_sys: wref<FHPreviewSystem>;
  public let m_sessionToken: Int32;
  public let m_attempt: Int32;

  public static func Create(sys: ref<FHPreviewSystem>, sessionToken: Int32, attempt: Int32) -> ref<FHPreviewCameraCallback> {
    let cb = new FHPreviewCameraCallback();
    cb.m_sys = sys;
    cb.m_sessionToken = sessionToken;
    cb.m_attempt = attempt;
    return cb;
  }

  public func Call() -> Void {
    if IsDefined(this.m_sys) {
      this.m_sys.PollCameraSpawn(this.m_sessionToken, this.m_attempt);
    };
  }
}

public class FHPreviewDummyCallback extends DelayCallback {
  public let m_sys: wref<FHPreviewSystem>;
  public let m_sessionToken: Int32;
  public let m_dummyToken: Int32;
  public let m_stage: Int32;
  public let m_attempt: Int32;

  public static func Create(sys: ref<FHPreviewSystem>, sessionToken: Int32, dummyToken: Int32, stage: Int32, attempt: Int32) -> ref<FHPreviewDummyCallback> {
    let cb = new FHPreviewDummyCallback();
    cb.m_sys = sys;
    cb.m_sessionToken = sessionToken;
    cb.m_dummyToken = dummyToken;
    cb.m_stage = stage;
    cb.m_attempt = attempt;
    return cb;
  }

  public func Call() -> Void {
    if IsDefined(this.m_sys) {
      this.m_sys.RunDummyApplyStage(this.m_sessionToken, this.m_dummyToken, this.m_stage, this.m_attempt);
    };
  }
}

public class FHPreviewSystem extends ScriptableSystem {
  // ---- Easy-to-adjust Fitting Room stage & camera framing constants ----
  public static func GetDummyPosition() -> Vector4 { return Vector4(-2330.92, 32.60, 13.06, 1.0); }
  public static func GetDummyBaseYaw() -> Float    { return 180.0; } // Faces South toward camera
  public static func GetCameraPosition() -> Vector4 { return Vector4(-2329.67, 28.30, 14.00, 1.0); }
  public static func GetCameraYaw() -> Float       { return 0.0; }   // Looks North toward stage
  public static func GetDefaultFOV() -> Float      { return 35.0; }  // Vertical FOV (~35 frames dummy in left half)

  private let m_active: Bool;
  private let m_sessionToken: Int32;
  private let m_targetWindowIdx: Int32;
  private let m_errorMessage: String;

  // Dedicated temporary preview dummy (NEVER added to m_mannequins or written to mannequins.txt)
  private let m_dummyID: EntityID;
  private let m_dummySpawned: Bool;
  private let m_dummyToken: Int32;
  private let m_dummyYawDeg: Float;

  // Dedicated free camera entity (V is never teleported)
  private let m_camID: EntityID;
  private let m_camSpawned: Bool;
  private let m_camComp: wref<CameraComponent>;
  private let m_camFov: Float;
  private let m_camLift: Float;     // view moved up or down by the mouse or arrow keys, metres
  private let m_camSide: Float;     // how far left of the middle of the screen the model stands, in half screen heights
  private let m_camHome: Vector4;   // the camera part's own place

  // Isolated Draft State (never touches live window mannequins until CommitDraftToWindow)
  private let m_draftIsMale: Bool;
  private let m_draftFinishIndex: Int32;
  private let m_draftPoseIndex: Int32;   // facing angle
  private let m_draftStanceIndex: Int32; // real pose, see FHPosePlayer
  private let m_poser: ref<FHPosePlayer>;
  private let m_settledToken: Int32;     // equals m_dummyToken once the model is dressed and frozen
  private let m_draftEntries: array<ref<FHSlotEntry>>;

  public static func GetInstance(gi: GameInstance) -> ref<FHPreviewSystem> {
    return GameInstance.GetScriptableSystemsContainer(gi).Get(n"FashionHouse.Preview.FHPreviewSystem") as FHPreviewSystem;
  }

  private func OnDetach() -> Void {
    this.ClosePreview();
  }

  private func MakeYawAngles(yawDeg: Float) -> EulerAngles {
    let e: EulerAngles;
    e.Yaw = yawDeg;
    return e;
  }

  private func NormalizeYaw(deg: Float) -> Float {
    let y = deg;
    while y > 180.0 { y -= 360.0; };
    while y < -180.0 { y += 360.0; };
    return y;
  }

  private func GetPoseRelativeYaw(poseIndex: Int32) -> Float {
    switch poseIndex {
      case 1: return 30.0;   // ANGLE L
      case 2: return -30.0;  // ANGLE R
      case 3: return 60.0;   // PROFILE L
      case 4: return -60.0;  // PROFILE R
    };
    return 0.0;              // FRONT
  }

  public func IsActive() -> Bool {
    return this.m_active;
  }

  public func GetErrorMessage() -> String {
    return this.m_errorMessage;
  }

  public func GetTargetWindowIndex() -> Int32 {
    return this.m_targetWindowIdx;
  }

  public func GetDraftIsMale() -> Bool {
    return this.m_draftIsMale;
  }

  public func GetDraftFinishIndex() -> Int32 {
    return this.m_draftFinishIndex;
  }

  public func GetDraftPoseIndex() -> Int32 {
    return this.m_draftPoseIndex;
  }

  public func GetDraftStanceIndex() -> Int32 {
    return this.m_draftStanceIndex;
  }

  public func GetDraftEntries() -> array<ref<FHSlotEntry>> {
    return this.m_draftEntries;
  }

  private func FailPreview(reason: String) -> Void {
    this.m_errorMessage = reason;
    this.ClosePreview();
  }

  public func LoadDraftFromWindow(windowIdx: Int32) -> Void {
    if !this.m_active {
      return;
    };
    let fhSys = FashionHouseSystem.GetInstance(this.GetGameInstance());
    this.m_targetWindowIdx = windowIdx;
    ArrayClear(this.m_draftEntries);
    if IsDefined(fhSys) {
      let m = fhSys.GetMannequin(windowIdx);
      if IsDefined(m) {
        this.m_draftIsMale = m.isMale;
        this.m_draftFinishIndex = m.finishIndex;
        this.m_draftPoseIndex = m.poseIndex;
        this.m_draftStanceIndex = m.stanceIndex;
        for e in m.entries {
          let copy = new FHSlotEntry();
          copy.slotID = e.slotID;
          copy.slotStr = e.slotStr;
          copy.itemStr = e.itemStr;
          ArrayPush(this.m_draftEntries, copy);
        };
      };
    };
    this.m_dummyYawDeg = this.NormalizeYaw(FHPreviewSystem.GetDummyBaseYaw() + this.GetPoseRelativeYaw(this.m_draftPoseIndex));
    this.SpawnPreviewDummy();
  }

  public func OpenPreview(windowIdx: Int32) -> Void {
    this.ClosePreview();

    this.m_errorMessage = "";
    this.m_sessionToken += 1;
    this.m_active = true;
    this.m_dummyYawDeg = FHPreviewSystem.GetDummyBaseYaw();
    this.m_camFov = FHPreviewSystem.GetDefaultFOV();

    this.LoadDraftFromWindow(windowIdx);
    if this.m_active {
      this.SpawnPreviewCamera();
    };
  }

  private func SpawnPreviewCamera() -> Void {
    let dyn = GameInstance.GetDynamicEntitySystem();
    if !IsDefined(dyn) || !dyn.IsReady() {
      this.FailPreview("DynamicEntitySystem not ready for preview camera");
      return;
    };

    let spec = new DynamicEntitySpec();
    spec.templatePath = r"base\\entities\\cameras\\simple_free_camera.ent";
    spec.position = FHPreviewSystem.GetCameraPosition();
    spec.orientation = EulerAngles.ToQuat(this.MakeYawAngles(FHPreviewSystem.GetCameraYaw()));
    spec.persistState = false;
    spec.persistSpawn = false;
    spec.alwaysSpawned = false;
    spec.spawnInView = true;
    spec.tags = [n"FashionHousePreviewCamera"];

    this.m_camID = dyn.CreateEntity(spec);
    if !EntityID.IsDefined(this.m_camID) {
      this.FailPreview("Failed to create preview camera entity");
      return;
    };
    this.m_camSpawned = true;
    this.m_camComp = null;

    GameInstance.GetDelaySystem(this.GetGameInstance()).DelayCallback(
      FHPreviewCameraCallback.Create(this, this.m_sessionToken, 1),
      0.10
    );
  }

  public func PollCameraSpawn(sessionToken: Int32, attempt: Int32) -> Void {
    if !this.m_active || this.m_sessionToken != sessionToken {
      return;
    };
    let gi = this.GetGameInstance();
    let entity = GameInstance.FindEntityByID(gi, this.m_camID) as Entity;
    if IsDefined(entity) {
      let cam = entity.FindComponentByName(n"camera") as CameraComponent;
      if IsDefined(cam) {
        this.m_camComp = cam;
        this.m_camHome = cam.GetLocalPosition();
        this.m_camLift = 0.0;
        this.m_camSide = this.GetDefaultSide();
        this.ApplyView();
        cam.Activate(0.0, false);
        return;
      };
    };

    if attempt >= 30 {
      this.FailPreview("Preview camera timed out while loading");
      return;
    };

    GameInstance.GetDelaySystem(gi).DelayCallback(
      FHPreviewCameraCallback.Create(this, sessionToken, attempt + 1),
      0.10
    );
  }

  private func DespawnPreviewDummy() -> Void {
    this.m_dummyToken += 1;
    if this.m_dummySpawned {
      let dyn = GameInstance.GetDynamicEntitySystem();
      if IsDefined(dyn) && dyn.IsReady() && EntityID.IsDefined(this.m_dummyID) {
        let dresser = FHDresser.GetInstance(this.GetGameInstance());
        if IsDefined(dresser) {
          dresser.Retire(this.m_dummyID);
        } else {
          dyn.DeleteEntity(this.m_dummyID);
        };
      };
      this.m_dummySpawned = false;
    };
    if IsDefined(this.m_poser) {
      this.m_poser.Clear();
    };
  }

  private func SpawnPreviewDummy() -> Void {
    if !this.m_active {
      return;
    };
    let dyn = GameInstance.GetDynamicEntitySystem();
    if !IsDefined(dyn) || !dyn.IsReady() {
      this.FailPreview("DynamicEntitySystem not ready for preview dummy");
      return;
    };

    this.DespawnPreviewDummy();
    if !IsDefined(this.m_poser) {
      this.m_poser = new FHPosePlayer();
    };

    let spec = new DynamicEntitySpec();
    if this.m_draftIsMale {
      spec.recordID = t"Character.FashionHouse_Mannequin_Male";
    } else {
      spec.recordID = t"Character.FashionHouse_Mannequin_Female";
    };
    spec.appearanceName = FashionHouseSystem.GetFinishCName(this.m_draftFinishIndex);
    spec.position = FHPreviewSystem.GetDummyPosition();
    spec.orientation = EulerAngles.ToQuat(this.MakeYawAngles(this.m_dummyYawDeg));
    spec.persistState = false;
    spec.persistSpawn = false;
    spec.alwaysSpawned = false;
    spec.spawnInView = true;
    spec.tags = [n"FashionHousePreviewDummy"];

    this.m_dummyID = dyn.CreateEntity(spec);
    if !EntityID.IsDefined(this.m_dummyID) {
      this.FailPreview("Failed to create preview mannequin entity");
      return;
    };
    this.m_dummySpawned = true;
    this.ScheduleDummyApply(0.55);
  }

  private func ScheduleDummyApply(initialDelay: Float) -> Void {
    if !this.m_active || !this.m_dummySpawned {
      return;
    };
    this.m_dummyToken += 1;
    let tok = this.m_dummyToken;
    GameInstance.GetDelaySystem(this.GetGameInstance()).DelayCallback(
      FHPreviewDummyCallback.Create(this, this.m_sessionToken, tok, 1, 1),
      initialDelay
    );
  }

  // Turn the frozen dummy on the spot. Still being dressed: stage 6 uses the new angle
  private func TurnDummyInPlace() -> Void {
    if !this.m_active || !this.m_dummySpawned || this.m_settledToken != this.m_dummyToken {
      return;
    };
    let npc = GameInstance.FindEntityByID(this.GetGameInstance(), this.m_dummyID) as NPCPuppet;
    if IsDefined(npc) && npc.IsAttached() {
      FHPosePlayer.Face(npc, this.m_dummyYawDeg);
    };
  }

  // Reuses the staged dressing timing from RunApplyStage, with a separate Stage 4 freeze once the garments have arrived
  public func RunDummyApplyStage(sessionToken: Int32, dummyToken: Int32, stage: Int32, attempt: Int32) -> Void {
    if !this.m_active || this.m_sessionToken != sessionToken || !this.m_dummySpawned || this.m_dummyToken != dummyToken {
      return;
    };

    let gi = this.GetGameInstance();
    let npc = GameInstance.FindEntityByID(gi, this.m_dummyID) as NPCPuppet;
    if !IsDefined(npc) || !npc.IsAttached() {
      if stage == 1 {
        if attempt >= 25 {
          this.FailPreview("Preview mannequin timed out while loading");
          return;
        };
        GameInstance.GetDelaySystem(gi).DelayCallback(
          FHPreviewDummyCallback.Create(this, sessionToken, dummyToken, 1, attempt + 1),
          0.20
        );
      };
      return;
    };

    let ts = GameInstance.GetTransactionSystem(gi);
    let ds = GameInstance.GetDelaySystem(gi);

    if stage == 1 {
      npc.UnsetIndividualTimeDilation(n"None");
      StatusEffectHelper.ApplyStatusEffect(npc, t"BaseStatusEffect.Invulnerable");
      FHPosePlayer.StopNoticing(npc);
      let finishApp = FashionHouseSystem.GetFinishCName(this.m_draftFinishIndex);
      if NotEquals(npc.GetCurrentAppearanceName(), finishApp) {
        npc.PrefetchAppearanceChange(finishApp);
        npc.ScheduleAppearanceChange(finishApp);
      };
      ds.DelayCallback(FHPreviewDummyCallback.Create(this, sessionToken, dummyToken, 2, 1), 0.35);
      return;
    };

    let slots: array<TweakDBID>;
    let items: array<String>;
    for e in this.m_draftEntries {
      ArrayPush(slots, e.slotID);
      ArrayPush(items, e.itemStr);
    };
    let dresser = FHDresser.GetInstance(gi);

    // Stage 2: the third-person item, before any clothes. No time limit here: the dresser itself decides when to go on without
    if stage == 2 {
      if !dresser.WearThirdPerson(npc) {
        ds.DelayCallback(FHPreviewDummyCallback.Create(this, sessionToken, dummyToken, 2, attempt + 1), 0.10);
        return;
      };
      dresser.Begin(npc);
      ds.DelayCallback(FHPreviewDummyCallback.Create(this, sessionToken, dummyToken, 10, 1), 0.10);
      return;
    };

    // Stage 10: the clothes, one step every 0.1 s
    if stage == 10 {
      if !dresser.Step(npc, slots, items) && attempt < 900 {
        ds.DelayCallback(FHPreviewDummyCallback.Create(this, sessionToken, dummyToken, 10, attempt + 1), 0.10);
        return;
      };
      ds.DelayCallback(FHPreviewDummyCallback.Create(this, sessionToken, dummyToken, 3, 1), 0.10);
      return;
    };

    // Stage 9: modded headgear, one at a time
    if stage == 9 {
      if !dresser.Fit(npc, slots, items) && attempt < 300 {
        ds.DelayCallback(FHPreviewDummyCallback.Create(this, sessionToken, dummyToken, 9, attempt + 1), 0.10);
        return;
      };
      let changed = false;
      for e in this.m_draftEntries {
        if !FHDresser.IsOldStyleHat(e.itemStr) && FHSlotHelper.ShowHeadgear(npc, e.itemStr, true) {
          changed = true;
        };
      };
      // Short pause so the last garment is drawn before freezing; longer if a hat has to load its other version
      ds.DelayCallback(FHPreviewDummyCallback.Create(this, sessionToken, dummyToken, 4, 1), changed ? 1.00 : 0.35);
      return;
    };

    // Stage 3: leave the model unfrozen and wait (up to 10 s) until every garment has arrived
    if stage == 3 {
      let waiting = false;
      for e in this.m_draftEntries {
        if dresser.IsExpected(npc, e.itemStr) && !IsDefined(ts.GetItemInSlot(npc, e.slotID)) {
          waiting = true;
        };
      };
      if !waiting {
        let fitter = FHHeadFitter.GetInstance(gi);
        for e in this.m_draftEntries {
          if fitter.IsWaiting(npc, e.slotID, e.itemStr) {
            waiting = true;
          };
        };
      };
      // Log the first look, two in between, and always the last one
      let report = !waiting || attempt == 1 || attempt == 4 || attempt == 12 || attempt >= 40;
      for e in this.m_draftEntries {
        let tid = TDBID.Create(e.itemStr);
        if report && IsDefined(TweakDBInterface.GetClothingRecord(tid)) {
          let itemObj = ts.GetItemInSlot(npc, e.slotID);
          let attached = IsDefined(itemObj);
          // The garment appearance name shows whether the game picked a male/female version
          let itemApp = attached ? NameToString(itemObj.GetCurrentAppearanceName()) : "-";
          let loading = ts.IsSlotSpawningItem(npc, e.slotID, ItemID.FromTDBID(tid));
          FTLog(s"[FashionHouse] Stage3 try=\(attempt) slot=\(e.slotStr) attached=\(attached) loading=\(loading) garment=\(itemApp)");
        };
      };
      if waiting && attempt < 40 {
        ds.DelayCallback(FHPreviewDummyCallback.Create(this, sessionToken, dummyToken, 3, attempt + 1), 0.25);
      } else {
        ds.DelayCallback(FHPreviewDummyCallback.Create(this, sessionToken, dummyToken, 9, 1), 0.05);
      };
      return;
    };

    let stance = FHPosePlayer.GetAnim(this.m_draftStanceIndex, this.m_draftIsMale);
    if stage == 4 && NotEquals(stance, n"None") {
      if this.m_poser.IsHolding(npc, stance) {
        ds.DelayCallback(FHPreviewDummyCallback.Create(this, sessionToken, dummyToken, 5, 1), 0.20);
        return;
      };
      this.m_poser.Prepare(npc, FHPreviewSystem.GetDummyPosition(), EulerAngles.ToQuat(this.MakeYawAngles(this.m_dummyYawDeg)));
      ds.DelayCallback(FHPreviewDummyCallback.Create(this, sessionToken, dummyToken, 7, 1), 0.10);
      return;
    };

    // Stage 7: tell the model to take the pose, as soon as the invisible pose holder is there
    if stage == 7 {
      if this.m_poser.Play(npc, stance) {
        ds.DelayCallback(FHPreviewDummyCallback.Create(this, sessionToken, dummyToken, 8, 1), 0.50);
      } else if attempt < 30 {
        ds.DelayCallback(FHPreviewDummyCallback.Create(this, sessionToken, dummyToken, 7, attempt + 1), 0.10);
      } else {
        FTLog("[FashionHouse] Pose preview: the pose holder did not appear");
        ds.DelayCallback(FHPreviewDummyCallback.Create(this, sessionToken, dummyToken, 5, 1), 0.10);
      };
      return;
    };

    if stage == 8 {
      this.m_poser.Repeat(npc);
      ds.DelayCallback(FHPreviewDummyCallback.Create(this, sessionToken, dummyToken, 5, 1), 1.20);
      return;
    };

    // Stage 6: dressed and frozen, now turn it to the chosen angle
    if stage == 6 {
      this.m_settledToken = dummyToken;
      this.TurnDummyInPlace();
      this.SetDummyShoeHeight(npc);
      return;
    };

    if stage == 4 {
      FHSlotHelper.PutOnFloor(npc, FHPreviewSystem.GetDummyPosition(), this.MakeYawAngles(this.m_dummyYawDeg), "preview");
      ds.DelayCallback(FHPreviewDummyCallback.Create(this, sessionToken, dummyToken, 5, 1), 0.20);
      return;
    };

    if stage == 5 {
      FHSlotHelper.LogFloor(npc, FHPreviewSystem.GetDummyPosition(), "preview");
      for e in this.m_draftEntries {
        FHSlotHelper.LogParts(npc, e.itemStr);
      };
      if NotEquals(stance, n"None") {
        this.m_poser.LogPose(npc, "preview");
        this.m_poser.Freeze(npc, n"FashionHousePreviewDummy");
      } else {
        npc.SetIndividualTimeDilation(n"FashionHousePreviewDummy", 0.0001);
      };
      ds.DelayCallback(FHPreviewDummyCallback.Create(this, sessionToken, dummyToken, 6, 1), 0.10);
    };
  }

  public func DraftEquipItem(slotID: TweakDBID, itemStr: String) -> Void {
    if !this.m_active {
      return;
    };
    // Picked by hand: a garment that was left off after a crash gets another try
    FHGuard.Get().Forgive(itemStr);
    let slotStr = TDBID.ToStringDEBUG(slotID);
    let updated = false;
    for e in this.m_draftEntries {
      if Equals(e.slotID, slotID) {
        e.itemStr = itemStr;
        e.slotStr = slotStr;
        updated = true;
        break;
      };
    };
    if !updated {
      let ne = new FHSlotEntry();
      ne.slotID = slotID;
      ne.slotStr = slotStr;
      ne.itemStr = itemStr;
      ArrayPush(this.m_draftEntries, ne);
    };

    let gi = this.GetGameInstance();
    let npc = GameInstance.FindEntityByID(gi, this.m_dummyID) as NPCPuppet;
    if IsDefined(npc) && npc.IsAttached() {
      // Unfreeze now, then equip 0.05s later in Stage 2 so the NPC is running at 1.0x time when AddItemToSlot fires
      npc.UnsetIndividualTimeDilation(n"None");
      this.m_dummyToken += 1;
      GameInstance.GetDelaySystem(gi).DelayCallback(
        FHPreviewDummyCallback.Create(this, this.m_sessionToken, this.m_dummyToken, 2, 1),
        0.05
      );
    };
  }

  public func DraftUnequipSlot(slotID: TweakDBID) -> Void {
    if !this.m_active {
      return;
    };
    let next: array<ref<FHSlotEntry>>;
    for e in this.m_draftEntries {
      if NotEquals(e.slotID, slotID) {
        ArrayPush(next, e);
      };
    };
    this.m_draftEntries = next;

    let gi = this.GetGameInstance();
    let npc = GameInstance.FindEntityByID(gi, this.m_dummyID) as NPCPuppet;
    if IsDefined(npc) && npc.IsAttached() {
      npc.UnsetIndividualTimeDilation(n"None");
      this.m_dummyToken += 1;
      // Stage 2 takes off what is no longer in the outfit, but not while something is loading
      GameInstance.GetDelaySystem(gi).DelayCallback(
        FHPreviewDummyCallback.Create(this, this.m_sessionToken, this.m_dummyToken, 2, 1),
        0.05
      );
    };
  }

  public func DraftStripAll() -> Void {
    if !this.m_active {
      return;
    };
    ArrayClear(this.m_draftEntries);
    this.ScheduleDummyApply(0.05);
  }

  public func DraftToggleGender() -> Void {
    if !this.m_active {
      return;
    };
    this.m_draftIsMale = !this.m_draftIsMale;
    // Respawn dummy with the new gender record and re-dress it (old dummy callbacks ignored via m_dummyToken)
    this.SpawnPreviewDummy();
  }

  public func DraftCycleFinish() -> Void {
    if !this.m_active {
      return;
    };
    this.m_draftFinishIndex = (this.m_draftFinishIndex + 1) % FashionHouseSystem.GetFinishCount();
    this.SpawnPreviewDummy();
  }

  // Choose a pose
  public func DraftSetStance(stanceIndex: Int32) -> Void {
    let next = FHPosePlayer.Clamp(stanceIndex);
    if !this.m_active || next == this.m_draftStanceIndex {
      return;
    };
    this.m_draftStanceIndex = next;
    let gi = this.GetGameInstance();
    let npc = GameInstance.FindEntityByID(gi, this.m_dummyID) as NPCPuppet;
    if !IsDefined(npc) || !npc.IsAttached() {
      this.SpawnPreviewDummy();
      return;
    };
    npc.UnsetIndividualTimeDilation(n"None");
    this.m_dummyToken += 1;
    // From stage 2, so that garments still on their way are waited for (stage 2 leaves worn ones alone)
    GameInstance.GetDelaySystem(gi).DelayCallback(
      FHPreviewDummyCallback.Create(this, this.m_sessionToken, this.m_dummyToken, 2, 1),
      0.05
    );
  }

  // The shoes on the model, "" = none
  public func GetDraftShoes() -> String {
    let slots: array<TweakDBID>;
    let items: array<String>;
    FHSlotEntry.Split(this.m_draftEntries, slots, items);
    return FHShoes.Find(slots, items);
  }

  private func SetDummyShoeHeight(npc: ref<NPCPuppet>) -> Void {
    let slots: array<TweakDBID>;
    let items: array<String>;
    FHSlotEntry.Split(this.m_draftEntries, slots, items);
    FHShoes.Apply(npc, slots, items);
  }

  // Raise or lower the model for its shoes, 0 = back to the start. Kept at once, for this shoe in every window
  public func DraftMoveShoes(mm: Int32) -> Void {
    let shoes = this.GetDraftShoes();
    if !this.m_active || Equals(shoes, "") {
      return;
    };
    FHShoes.Service().Set(shoes, mm == 0 ? 0 : FHShoes.Service().Get(shoes) + mm);
    let npc = GameInstance.FindEntityByID(this.GetGameInstance(), this.m_dummyID) as NPCPuppet;
    if IsDefined(npc) && npc.IsAttached() && this.m_settledToken == this.m_dummyToken {
      this.SetDummyShoeHeight(npc);
    };
  }

  public func DraftSetFacing(poseIndex: Int32) -> Void {
    if !this.m_active {
      return;
    };
    this.m_draftPoseIndex = poseIndex;
    this.m_dummyYawDeg = this.NormalizeYaw(FHPreviewSystem.GetDummyBaseYaw() + this.GetPoseRelativeYaw(this.m_draftPoseIndex));
    this.TurnDummyInPlace();
  }

  public func DraftLoadLookbook(lbIndex: Int32) -> Void {
    if !this.m_active {
      return;
    };
    let fhSys = FashionHouseSystem.GetInstance(this.GetGameInstance());
    if !IsDefined(fhSys) {
      return;
    };
    let lbs = fhSys.GetLookbooks();
    if lbIndex < 0 || lbIndex >= ArraySize(lbs) {
      return;
    };
    let lb = lbs[lbIndex];
    let rigChanged = NotEquals(this.m_draftIsMale, lb.isMale);
    this.m_draftIsMale = lb.isMale;
    ArrayClear(this.m_draftEntries);
    for e in lb.entries {
      let copy = new FHSlotEntry();
      copy.slotID = e.slotID;
      copy.slotStr = e.slotStr;
      copy.itemStr = e.itemStr;
      ArrayPush(this.m_draftEntries, copy);
    };
    if rigChanged {
      this.SpawnPreviewDummy();
    } else {
      this.ScheduleDummyApply(0.05);
    };
  }

  public func DraftSaveLookbook() -> Void {
    if !this.m_active {
      return;
    };
    let fhSys = FashionHouseSystem.GetInstance(this.GetGameInstance());
    if IsDefined(fhSys) {
      fhSys.SaveLookbookFromDraft(this.m_draftIsMale, this.m_draftEntries, "");
    };
  }

  public func RotatePreview(deltaDeg: Float) -> Void {
    if !this.m_active {
      return;
    };
    this.m_dummyYawDeg = this.NormalizeYaw(this.m_dummyYawDeg + deltaDeg);
    this.TurnDummyInPlace();
  }

  public func ResetPreviewView() -> Void {
    if !this.m_active {
      return;
    };
    this.m_dummyYawDeg = this.NormalizeYaw(FHPreviewSystem.GetDummyBaseYaw() + this.GetPoseRelativeYaw(this.m_draftPoseIndex));
    this.m_camFov = FHPreviewSystem.GetDefaultFOV();
    this.m_camLift = 0.0;
    this.m_camSide = this.GetDefaultSide();
    this.ApplyView();
    this.TurnDummyInPlace();
  }

  // Moves the view up (+) or down (-), from the shoes to just above the head
  public func LiftPreview(delta: Float) -> Void {
    if !this.m_active {
      return;
    };
    this.m_camLift = ClampF(this.m_camLift + delta, -1.0, 0.9);
    this.ApplyView();
  }

  // The model stands to the left of the camera's middle, because the menu covers the right half. Zooming only narrows
  // the view, which pushed the model out at the side. So the camera also moves sideways: the model keeps its place
  private func ApplyView() -> Void {
    if IsDefined(this.m_camComp) {
      let p = this.m_camHome;
      p.X += this.m_camSide * this.GetHalfHeight(this.m_camFov) - this.GetSideDistance();
      p.Z += this.m_camLift;
      this.m_camComp.SetLocalPosition(p);
      this.m_camComp.SetFOV(this.m_camFov);
    };
  }

  // Half of what the camera sees from top to bottom, at the model, in metres
  private func GetHalfHeight(fov: Float) -> Float {
    let model = FHPreviewSystem.GetDummyPosition();
    let camera = FHPreviewSystem.GetCameraPosition();
    return (model.Y - camera.Y) * TanF(Deg2Rad(fov * 0.5));
  }

  private func GetSideDistance() -> Float {
    let model = FHPreviewSystem.GetDummyPosition();
    let camera = FHPreviewSystem.GetCameraPosition();
    return camera.X - model.X;
  }

  private func GetDefaultSide() -> Float {
    return this.GetSideDistance() / this.GetHalfHeight(FHPreviewSystem.GetDefaultFOV());
  }

  // Moves the model in the picture with the mouse: right and down are positive, in mouse steps
  public func MovePreview(right: Float, down: Float) -> Void {
    if !this.m_active {
      return;
    };
    this.m_camSide = ClampF(this.m_camSide - right / 720.0, 0.25, 1.6);
    this.LiftPreview(down / 720.0 * this.GetHalfHeight(this.m_camFov));
  }

  public func ZoomPreview(fovDelta: Float) -> Void {
    if !this.m_active {
      return;
    };
    // Lower FOV = zoom in, higher FOV = zoom out
    // Smaller steps when zoomed in, so it feels even
    this.m_camFov = ClampF(this.m_camFov * (1.0 - fovDelta / 35.0), 9.0, 50.0);
    this.ApplyView();
  }

  public func CommitDraftToWindow() -> Void {
    if !this.m_active {
      return;
    };
    let fhSys = FashionHouseSystem.GetInstance(this.GetGameInstance());
    if IsDefined(fhSys) {
      fhSys.ApplyDraftToWindow(
        this.m_targetWindowIdx,
        this.m_draftIsMale,
        this.m_draftFinishIndex,
        this.m_draftPoseIndex,
        this.m_draftStanceIndex,
        this.m_draftEntries
      );
    };
    // The preview stays open: the menu closes it once the window model is ready
  }

  public func GetTargetWindow() -> Int32 {
    return this.m_targetWindowIdx;
  }

  public func ClosePreview() -> Void {
    this.m_sessionToken += 1;
    this.m_active = false;

    // 1. Deactivate free camera & reactivate V's FPP camera
    if IsDefined(this.m_camComp) {
      this.m_camComp.Deactivate(0.0, false);
      this.m_camComp = null;
    };
    let gi = this.GetGameInstance();
    let player = GameInstance.GetPlayerSystem(gi).GetLocalPlayerMainGameObject() as PlayerPuppet;
    if IsDefined(player) {
      let fpp = player.GetFPPCameraComponent();
      if IsDefined(fpp) {
        fpp.Activate(0.0, false);
      };
    };

    // 2. Delete temporary free camera entity
    if this.m_camSpawned {
      let dyn = GameInstance.GetDynamicEntitySystem();
      if IsDefined(dyn) && dyn.IsReady() && EntityID.IsDefined(this.m_camID) {
        dyn.DeleteEntity(this.m_camID);
      };
      this.m_camSpawned = false;
    };

    // 3. Delete temporary Fitting Room preview dummy
    this.DespawnPreviewDummy();
  }
}
