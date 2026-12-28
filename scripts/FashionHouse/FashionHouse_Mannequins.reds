// Fashion House — 4 Player-Dressable Window Mannequins + Lookbook Storage

module FashionHouse.Mannequins
import EquipmentEx.*
import FashionHouse.Catalog.*
import FashionHouse.Storage.*
import RedFileSystem.*

public class FHSlotEntry {
  public let slotID: TweakDBID;
  public let slotStr: String;
  public let itemStr: String;
}

public class FHMannequinState {
  public let index: Int32;
  public let isMale: Bool;
  public let poseIndex: Int32;
  public let finishIndex: Int32;
  public let entries: array<ref<FHSlotEntry>>;
  public let entityID: EntityID;
  public let spawned: Bool;
  public let applyToken: Int32;
}

public class FHLookbook {
  public let name: String;
  public let isMale: Bool;
  public let entries: array<ref<FHSlotEntry>>;
}

public class FHDraftSnapshot {
  public let isMale: Bool;
  public let poseIndex: Int32;
  public let finishIndex: Int32;
  public let entries: array<ref<FHSlotEntry>>;
}

public class FHProximityCallback extends DelayCallback {
  public let m_sys: wref<FashionHouseSystem>;

  public static func Create(sys: ref<FashionHouseSystem>) -> ref<FHProximityCallback> {
    let cb = new FHProximityCallback();
    cb.m_sys = sys;
    return cb;
  }

  public func Call() -> Void {
    if IsDefined(this.m_sys) {
      this.m_sys.TickProximity();
    };
  }
}

public class FHApplyMannequinCallback extends DelayCallback {
  public let m_sys: wref<FashionHouseSystem>;
  public let m_index: Int32;
  public let m_token: Int32;
  public let m_stage: Int32;
  public let m_yawDeg: Float;

  public static func Create(sys: ref<FashionHouseSystem>, index: Int32, token: Int32, stage: Int32) -> ref<FHApplyMannequinCallback> {
    let cb = new FHApplyMannequinCallback();
    cb.m_sys = sys;
    cb.m_index = index;
    cb.m_token = token;
    cb.m_stage = stage;
    cb.m_yawDeg = 90.0;
    return cb;
  }

  public static func CreateRotate(sys: ref<FashionHouseSystem>, index: Int32, token: Int32, stage: Int32, yawDeg: Float) -> ref<FHApplyMannequinCallback> {
    let cb = new FHApplyMannequinCallback();
    cb.m_sys = sys;
    cb.m_index = index;
    cb.m_token = token;
    cb.m_stage = stage;
    cb.m_yawDeg = yawDeg;
    return cb;
  }

  public func Call() -> Void {
    if IsDefined(this.m_sys) {
      if this.m_stage == 10 || this.m_stage == 11 {
        this.m_sys.RunRotateStage(this.m_index, this.m_token, this.m_stage, this.m_yawDeg);
      } else {
        this.m_sys.RunApplyStage(this.m_index, this.m_token, this.m_stage);
      };
    };
  }
}

public class FashionHouseSystem extends ScriptableSystem {
  private let m_mannequins: array<ref<FHMannequinState>>;
  private let m_lookbooks: array<ref<FHLookbook>>;
  private let m_catalog: ref<FHCatalog>;
  private let m_initialized: Bool;
  private let m_tickRunning: Bool;
  private let m_windowActive: Bool;
  private let m_gameController: wref<inkGameController>;
  private let m_previewActive: Bool;
  private let m_previewIndex: Int32;
  private let m_previewYawDeg: Float;
  private let m_backupSnapshot: ref<FHDraftSnapshot>;
  private let m_hasSavedPlayerPose: Bool;
  private let m_savedPlayerPos: Vector4;
  private let m_savedPlayerYaw: Float;

  public func SetGameController(ctrl: wref<inkGameController>) -> Void {
    this.m_gameController = ctrl;
  }

  public func GetGameController() -> wref<inkGameController> {
    return this.m_gameController;
  }

  public static func GetInstance(gi: GameInstance) -> ref<FashionHouseSystem> {
    return GameInstance.GetScriptableSystemsContainer(gi).Get(n"FashionHouse.Mannequins.FashionHouseSystem") as FashionHouseSystem;
  }

  private func OnAttach() -> Void {
    this.EnsureInitialized();
  }

  private func OnPlayerAttach(request: ref<PlayerAttachRequest>) -> Void {
    this.EnsureInitialized();
    this.StartProximityLoop();
  }

  private func OnDetach() -> Void {
    this.m_tickRunning = false;
    this.DespawnAllMannequins();
  }

  public func EnsureInitialized() -> Void {
    if this.m_initialized {
      return;
    };
    this.m_initialized = true;
    this.m_catalog = new FHCatalog();

    ArrayClear(this.m_mannequins);
    let i = 0;
    while i < 4 {
      let m = new FHMannequinState();
      m.index = i;
      m.isMale = false;
      m.poseIndex = 0;
      m.finishIndex = 0;
      m.spawned = false;
      m.applyToken = 0;
      ArrayPush(this.m_mannequins, m);
      i += 1;
    };

    this.LoadMannequins();
    this.LoadLookbooks();
  }

  public func GetCatalog() -> ref<FHCatalog> {
    this.EnsureInitialized();
    this.m_catalog.EnsureBuilt(this.GetGameInstance());
    return this.m_catalog;
  }

  public func GetMannequin(index: Int32) -> ref<FHMannequinState> {
    this.EnsureInitialized();
    if index >= 0 && index < ArraySize(this.m_mannequins) {
      return this.m_mannequins[index];
    };
    return null;
  }

  public func GetLookbooks() -> array<ref<FHLookbook>> {
    this.EnsureInitialized();
    return this.m_lookbooks;
  }

  private func GetWindowCenter() -> Vector4 {
    return Vector4(-2335.25, 21.30, 13.42, 1.0);
  }

  public static func GetFinishCount() -> Int32 {
    return 4;
  }

  public static func GetFinishName(finishIndex: Int32) -> String {
    switch finishIndex {
      case 0: return "WHITE";
      case 1: return "BLACK";
      case 2: return "CHROME";
      case 3: return "GOLD";
    };
    return "WHITE";
  }

  public static func GetFinishCName(finishIndex: Int32) -> CName {
    switch finishIndex {
      case 0: return n"white";
      case 1: return n"black";
      case 2: return n"chrome";
      case 3: return n"gold";
    };
    return n"white";
  }

  public static func GetPoseCount() -> Int32 {
    return 5;
  }

  public static func GetPoseName(poseIndex: Int32) -> String {
    switch poseIndex {
      case 0: return "FRONT";
      case 1: return "ANGLE L";
      case 2: return "ANGLE R";
      case 3: return "PROFILE L";
      case 4: return "PROFILE R";
    };
    return "FRONT";
  }

  private func GetPoseYawDeg(poseIndex: Int32) -> Float {
    // Base +90 deg faces West (-X) straight out the display window
    switch poseIndex {
      case 1: return 120.0;
      case 2: return 60.0;
      case 3: return 150.0;
      case 4: return 30.0;
    };
    return 90.0;
  }

  private func MakeYawAngles(yawDeg: Float) -> EulerAngles {
    let e: EulerAngles;
    e.Yaw = yawDeg;
    return e;
  }

  private func GetPoseOrientation(poseIndex: Int32) -> Quaternion {
    return EulerAngles.ToQuat(this.MakeYawAngles(this.GetPoseYawDeg(poseIndex)));
  }

  private func CloneEntries(src: array<ref<FHSlotEntry>>) -> array<ref<FHSlotEntry>> {
    let dst: array<ref<FHSlotEntry>>;
    for e in src {
      let copy = new FHSlotEntry();
      copy.slotID = e.slotID;
      copy.slotStr = e.slotStr;
      copy.itemStr = e.itemStr;
      ArrayPush(dst, copy);
    };
    return dst;
  }

  public func BeginPreviewSession(index: Int32) -> Void {
    let m = this.GetMannequin(index);
    if !IsDefined(m) {
      return;
    };
    if this.m_previewActive && this.m_previewIndex != index {
      this.CommitPreviewSession();
    };
    let snap = new FHDraftSnapshot();
    snap.isMale = m.isMale;
    snap.poseIndex = m.poseIndex;
    snap.finishIndex = m.finishIndex;
    snap.entries = this.CloneEntries(m.entries);
    this.m_backupSnapshot = snap;
    this.m_previewActive = true;
    this.m_previewIndex = index;
    this.m_previewYawDeg = -90.0; // Face East (+X) directly toward V inside the studio

    // Save V's position once per menu open, then frame V facing the mannequin in the left half of the screen
    this.FrameCameraOnMannequin(index);
    this.ApplyPreviewRotation();
  }

  private func FrameCameraOnMannequin(index: Int32) -> Void {
    let gi = this.GetGameInstance();
    let player = GameInstance.GetPlayerSystem(gi).GetLocalPlayerMainGameObject() as PlayerPuppet;
    if !IsDefined(player) {
      return;
    };
    if !this.m_hasSavedPlayerPose {
      this.m_savedPlayerPos = player.GetWorldPosition();
      this.m_savedPlayerYaw = player.GetWorldYaw();
      this.m_hasSavedPlayerPose = true;
    };
    // Stand 3.3m East of the mannequin, shifted +0.85m North (+Y = right when facing West) so the
    // full-body mannequin sits squarely in the LEFT viewport while the catalog fills the RIGHT half.
    let manPos = this.GetMannequinPosition(index);
    let viewPos = Vector4(-2331.95, manPos.Y + 0.85, 12.84, 1.0);
    GameInstance.GetTeleportationFacility(gi).Teleport(player, viewPos, this.MakeYawAngles(90.0));
    let fpp = player.GetFPPCameraComponent();
    if IsDefined(fpp) {
      fpp.ResetPitch();
    };
  }

  private func RestorePlayerCamera() -> Void {
    if !this.m_hasSavedPlayerPose {
      return;
    };
    this.m_hasSavedPlayerPose = false;
    let gi = this.GetGameInstance();
    let player = GameInstance.GetPlayerSystem(gi).GetLocalPlayerMainGameObject() as PlayerPuppet;
    if IsDefined(player) {
      GameInstance.GetTeleportationFacility(gi).Teleport(
        player,
        this.m_savedPlayerPos,
        this.MakeYawAngles(this.m_savedPlayerYaw)
      );
    };
  }

  public func IsPreviewSessionActive() -> Bool {
    return this.m_previewActive;
  }

  public func RotatePreview(deltaDeg: Float) -> Void {
    if !this.m_previewActive {
      return;
    };
    this.m_previewYawDeg += deltaDeg;
    while this.m_previewYawDeg > 180.0 {
      this.m_previewYawDeg -= 360.0;
    };
    while this.m_previewYawDeg < -180.0 {
      this.m_previewYawDeg += 360.0;
    };
    this.ApplyPreviewRotation();
  }

  public func SetPreviewYaw(yawDeg: Float) -> Void {
    if !this.m_previewActive {
      return;
    };
    this.m_previewYawDeg = yawDeg;
    this.ApplyPreviewRotation();
  }

  private func TeleportMannequinWithUnfreeze(index: Int32, yawDeg: Float) -> Void {
    let m = this.GetMannequin(index);
    if !IsDefined(m) || !m.spawned {
      return;
    };
    let gi = this.GetGameInstance();
    let npc = GameInstance.FindEntityByID(gi, m.entityID) as NPCPuppet;
    if IsDefined(npc) && npc.IsAttached() {
      // Stage 10: unfreeze now, then teleport 0.05s later so the engine is running at 1.0x time
      npc.UnsetIndividualTimeDilation(n"None");
      m.applyToken += 1;
      GameInstance.GetDelaySystem(gi).DelayCallback(
        FHApplyMannequinCallback.CreateRotate(this, index, m.applyToken, 10, yawDeg),
        0.05
      );
    };
  }

  public func RunRotateStage(index: Int32, token: Int32, stage: Int32, yawDeg: Float) -> Void {
    let m = this.GetMannequin(index);
    if !IsDefined(m) || !m.spawned || m.applyToken != token {
      return;
    };
    let gi = this.GetGameInstance();
    let npc = GameInstance.FindEntityByID(gi, m.entityID) as NPCPuppet;
    if !IsDefined(npc) || !npc.IsAttached() {
      return;
    };
    if stage == 10 {
      let basePos = this.GetMannequinPosition(index);
      let nudgePos = Vector4(basePos.X, basePos.Y, basePos.Z + 0.002, 1.0);
      GameInstance.GetTeleportationFacility(gi).Teleport(npc, nudgePos, this.MakeYawAngles(yawDeg));
      GameInstance.GetDelaySystem(gi).DelayCallback(
        FHApplyMannequinCallback.CreateRotate(this, index, token, 11, yawDeg),
        0.15
      );
      return;
    };
    if stage == 11 {
      // Verify the NPC actually rotated; if Teleport ignored yaw on this puppet, respawn with exact orientation
      let curYaw = npc.GetWorldYaw();
      let diff = AbsF(AngleDistance(curYaw, yawDeg));
      if diff > 12.0 {
        this.SpawnMannequin(index);
      } else {
        npc.SetIndividualTimeDilation(n"FashionHouseMannequin", 0.0001);
      };
    };
  }

  private func ApplyPreviewRotation() -> Void {
    if !this.m_previewActive {
      return;
    };
    this.TeleportMannequinWithUnfreeze(this.m_previewIndex, this.m_previewYawDeg);
  }

  public func CommitPreviewSession() -> Void {
    if !this.m_previewActive {
      return;
    };
    let idx = this.m_previewIndex;
    this.m_previewActive = false;
    this.m_previewIndex = -1;
    this.m_backupSnapshot = null;

    this.SaveMannequins();

    let m = this.GetMannequin(idx);
    if IsDefined(m) && m.spawned {
      this.TeleportMannequinWithUnfreeze(idx, this.GetPoseYawDeg(m.poseIndex));
    };
    this.RestorePlayerCamera();
  }

  public func CancelPreviewSession() -> Void {
    if !this.m_previewActive {
      return;
    };
    let idx = this.m_previewIndex;
    let snap = this.m_backupSnapshot;
    this.m_previewActive = false;
    this.m_previewIndex = -1;
    this.m_backupSnapshot = null;

    let m = this.GetMannequin(idx);
    if IsDefined(m) && IsDefined(snap) {
      m.isMale = snap.isMale;
      m.poseIndex = snap.poseIndex;
      m.finishIndex = snap.finishIndex;
      m.entries = this.CloneEntries(snap.entries);
      this.SpawnMannequin(idx);
    };
    this.RestorePlayerCamera();
  }

  public func GetPanelPosition(index: Int32) -> Vector4 {
    let y = 18.60 + Cast<Float>(index) * 1.80;
    return Vector4(-2333.75, y, 12.84, 1.0);
  }

  public func GetNearestPanelIndex() -> Int32 {
    let gi = this.GetGameInstance();
    let player = GameInstance.GetPlayerSystem(gi).GetLocalPlayerMainGameObject();
    if !IsDefined(player) {
      return 0;
    };
    let ppos = player.GetWorldPosition();
    let bestIdx = 0;
    let bestDist = 999999.0;
    let i = 0;
    while i < 4 {
      let d = Vector4.Distance(ppos, this.GetPanelPosition(i));
      if d < bestDist {
        bestDist = d;
        bestIdx = i;
      };
      i += 1;
    };
    return bestIdx;
  }

  private func GetMannequinPosition(index: Int32) -> Vector4 {
    let y = 18.60 + Cast<Float>(index) * 1.80;
    return Vector4(-2335.25, y, 13.42, 1.0);
  }

  private func StartProximityLoop() -> Void {
    if this.m_tickRunning {
      return;
    };
    this.m_tickRunning = true;
    GameInstance.GetDelaySystem(this.GetGameInstance()).DelayCallback(FHProximityCallback.Create(this), 1.5);
  }

  public func TickProximity() -> Void {
    if !this.m_tickRunning {
      return;
    };

    let gi = this.GetGameInstance();
    let player = GameInstance.GetPlayerSystem(gi).GetLocalPlayerMainGameObject();
    if IsDefined(player) {
      let dist = Vector4.Distance(player.GetWorldPosition(), this.GetWindowCenter());
      if !this.m_windowActive && dist < 45.0 {
        this.m_windowActive = true;
        this.SpawnAllMannequins();
      } else if this.m_windowActive && dist > 65.0 {
        this.m_windowActive = false;
        this.DespawnAllMannequins();
      };
    };

    GameInstance.GetDelaySystem(gi).DelayCallback(FHProximityCallback.Create(this), 1.5);
  }

  public func SpawnAllMannequins() -> Void {
    this.EnsureInitialized();
    let i = 0;
    while i < 4 {
      this.SpawnMannequin(i);
      i += 1;
    };
  }

  public func DespawnAllMannequins() -> Void {
    let dyn = GameInstance.GetDynamicEntitySystem();
    let i = 0;
    while i < ArraySize(this.m_mannequins) {
      let m = this.m_mannequins[i];
      if m.spawned {
        m.applyToken += 1;
        if IsDefined(dyn) && dyn.IsReady() && EntityID.IsDefined(m.entityID) {
          dyn.DeleteEntity(m.entityID);
        };
        m.spawned = false;
      };
      i += 1;
    };
  }

  public func SpawnMannequin(index: Int32) -> Void {
    let m = this.GetMannequin(index);
    if !IsDefined(m) {
      return;
    };
    let dyn = GameInstance.GetDynamicEntitySystem();
    if !IsDefined(dyn) || !dyn.IsReady() {
      return;
    };

    if m.spawned && EntityID.IsDefined(m.entityID) {
      dyn.DeleteEntity(m.entityID);
      m.spawned = false;
    };

    let spec = new DynamicEntitySpec();
    if m.isMale {
      spec.recordID = t"Character.FashionHouse_Mannequin_Male";
    } else {
      spec.recordID = t"Character.FashionHouse_Mannequin_Female";
    };
    spec.appearanceName = FashionHouseSystem.GetFinishCName(m.finishIndex);
    spec.position = this.GetMannequinPosition(index);
    if this.m_previewActive && this.m_previewIndex == index {
      spec.orientation = EulerAngles.ToQuat(this.MakeYawAngles(this.m_previewYawDeg));
    } else {
      spec.orientation = this.GetPoseOrientation(m.poseIndex);
    };
    spec.persistState = false;
    spec.persistSpawn = false;
    spec.alwaysSpawned = false;
    spec.spawnInView = true;
    spec.tags = [n"FashionHouseMannequin"];

    m.entityID = dyn.CreateEntity(spec);
    m.spawned = true;
    this.ScheduleApply(index, 0.70);
  }

  private func ScheduleApply(index: Int32, initialDelay: Float) -> Void {
    let m = this.GetMannequin(index);
    if !IsDefined(m) || !m.spawned {
      return;
    };
    m.applyToken += 1;
    let tok = m.applyToken;
    GameInstance.GetDelaySystem(this.GetGameInstance()).DelayCallback(
      FHApplyMannequinCallback.Create(this, index, tok, 1),
      initialDelay
    );
  }

  public func RunApplyStage(index: Int32, token: Int32, stage: Int32) -> Void {
    let m = this.GetMannequin(index);
    if !IsDefined(m) || !m.spawned || m.applyToken != token {
      return;
    };

    let gi = this.GetGameInstance();
    let npc = GameInstance.FindEntityByID(gi, m.entityID) as NPCPuppet;
    if !IsDefined(npc) || !npc.IsAttached() {
      if stage == 1 {
        // Entity still streaming in; retry briefly
        GameInstance.GetDelaySystem(gi).DelayCallback(
          FHApplyMannequinCallback.Create(this, index, token, 1),
          0.35
        );
      };
      return;
    };

    let ts = GameInstance.GetTransactionSystem(gi);
    let ds = GameInstance.GetDelaySystem(gi);

    if stage == 1 {
      npc.UnsetIndividualTimeDilation(n"None");
      StatusEffectHelper.ApplyStatusEffect(npc, t"BaseStatusEffect.Invulnerable");
      let finishApp = FashionHouseSystem.GetFinishCName(m.finishIndex);
      if NotEquals(npc.GetCurrentAppearanceName(), finishApp) {
        npc.PrefetchAppearanceChange(finishApp);
        npc.ScheduleAppearanceChange(finishApp);
      };
      let allSlots = FHSlotHelper.GetAllOutfitSlotIDs();
      for s in allSlots {
        ts.RemoveItemFromSlot(npc, s);
      };
      ds.DelayCallback(FHApplyMannequinCallback.Create(this, index, token, 2), 0.35);
      return;
    };

    if stage == 2 {
      for e in m.entries {
        let tid = TDBID.Create(e.itemStr);
        if IsDefined(TweakDBInterface.GetClothingRecord(tid)) {
          let itemID = ItemID.FromTDBID(tid);
          if ItemID.IsValid(itemID) {
            ts.RemoveItemFromSlot(npc, e.slotID);
            ts.GiveItem(npc, itemID, 1);
            ts.AddItemToSlot(npc, e.slotID, itemID, true);
          };
        };
      };
      ds.DelayCallback(FHApplyMannequinCallback.Create(this, index, token, 3), 0.30);
      return;
    };

    if stage == 3 {
      // Settle pass for any slot that did not attach on first pass
      for e in m.entries {
        if !IsDefined(ts.GetItemInSlot(npc, e.slotID)) {
          let tid = TDBID.Create(e.itemStr);
          if IsDefined(TweakDBInterface.GetClothingRecord(tid)) {
            let itemID = ItemID.FromTDBID(tid);
            if ItemID.IsValid(itemID) {
              ts.RemoveItemFromSlot(npc, e.slotID);
              ts.GiveItem(npc, itemID, 1);
              ts.AddItemToSlot(npc, e.slotID, itemID, true);
            };
          };
        };
      };

      // Freeze completely motionless like a display mannequin
      npc.SetIndividualTimeDilation(n"FashionHouseMannequin", 0.0001);
    };
  }

  public func EquipItem(index: Int32, slotID: TweakDBID, itemStr: String) -> Void {
    let m = this.GetMannequin(index);
    if !IsDefined(m) {
      return;
    };

    let slotStr = TDBID.ToStringDEBUG(slotID);
    let updated = false;
    for e in m.entries {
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
      ArrayPush(m.entries, ne);
    };

    if !this.m_previewActive {
      this.SaveMannequins();
    };

    // Instant live equip on the spawned mannequin (unfreeze first so mesh attaches immediately)
    let gi = this.GetGameInstance();
    let npc = GameInstance.FindEntityByID(gi, m.entityID) as NPCPuppet;
    if IsDefined(npc) && npc.IsAttached() {
      npc.UnsetIndividualTimeDilation(n"None");
      let ts = GameInstance.GetTransactionSystem(gi);
      let tid = TDBID.Create(itemStr);
      let itemID = ItemID.FromTDBID(tid);
      if ItemID.IsValid(itemID) {
        ts.RemoveItemFromSlot(npc, slotID);
        ts.GiveItem(npc, itemID, 1);
        ts.AddItemToSlot(npc, slotID, itemID, true);
        // Settle pass and re-freeze after garment attaches
        m.applyToken += 1;
        GameInstance.GetDelaySystem(gi).DelayCallback(
          FHApplyMannequinCallback.Create(this, index, m.applyToken, 3),
          0.45
        );
      };
    } else if !m.spawned {
      this.m_windowActive = true;
      this.SpawnAllMannequins();
    };
  }

  public func UnequipSlot(index: Int32, slotID: TweakDBID) -> Void {
    let m = this.GetMannequin(index);
    if !IsDefined(m) {
      return;
    };

    let next: array<ref<FHSlotEntry>>;
    for e in m.entries {
      if NotEquals(e.slotID, slotID) {
        ArrayPush(next, e);
      };
    };
    m.entries = next;
    if !this.m_previewActive {
      this.SaveMannequins();
    };

    let gi = this.GetGameInstance();
    let npc = GameInstance.FindEntityByID(gi, m.entityID) as NPCPuppet;
    if IsDefined(npc) && npc.IsAttached() {
      npc.UnsetIndividualTimeDilation(n"None");
      GameInstance.GetTransactionSystem(gi).RemoveItemFromSlot(npc, slotID);
      m.applyToken += 1;
      GameInstance.GetDelaySystem(gi).DelayCallback(
        FHApplyMannequinCallback.Create(this, index, m.applyToken, 3),
        0.35
      );
    };
  }

  public func StripMannequin(index: Int32) -> Void {
    let m = this.GetMannequin(index);
    if !IsDefined(m) {
      return;
    };
    ArrayClear(m.entries);
    if !this.m_previewActive {
      this.SaveMannequins();
    };
    this.ScheduleApply(index, 0.05);
  }

  public func ToggleMannequinGender(index: Int32) -> Void {
    let m = this.GetMannequin(index);
    if !IsDefined(m) {
      return;
    };
    m.isMale = !m.isMale;
    if !this.m_previewActive {
      this.SaveMannequins();
    };
    this.SpawnMannequin(index);
  }

  public func CycleMannequinPose(index: Int32) -> Void {
    let m = this.GetMannequin(index);
    if !IsDefined(m) {
      return;
    };
    m.poseIndex = (m.poseIndex + 1) % FashionHouseSystem.GetPoseCount();
    if !this.m_previewActive {
      this.SaveMannequins();
    };
    this.SpawnMannequin(index);
  }

  public func CycleMannequinFinish(index: Int32) -> Void {
    let m = this.GetMannequin(index);
    if !IsDefined(m) {
      return;
    };
    m.finishIndex = (m.finishIndex + 1) % FashionHouseSystem.GetFinishCount();
    if !this.m_previewActive {
      this.SaveMannequins();
    };
    this.SpawnMannequin(index);
  }

  public func SaveLookbookFromMannequin(index: Int32, lookName: String) -> Void {
    let m = this.GetMannequin(index);
    if !IsDefined(m) || ArraySize(m.entries) == 0 {
      return;
    };

    let cleanName = lookName;
    if Equals(cleanName, "") {
      cleanName = s"Look #\(ArraySize(this.m_lookbooks) + 1)";
    };

    let lb = new FHLookbook();
    lb.name = cleanName;
    lb.isMale = m.isMale;
    for e in m.entries {
      let copy = new FHSlotEntry();
      copy.slotID = e.slotID;
      copy.slotStr = e.slotStr;
      copy.itemStr = e.itemStr;
      ArrayPush(lb.entries, copy);
    };
    ArrayPush(this.m_lookbooks, lb);
    this.SaveLookbooks();
  }

  public func ApplyLookbookToMannequin(index: Int32, lbIndex: Int32) -> Void {
    let m = this.GetMannequin(index);
    if !IsDefined(m) || lbIndex < 0 || lbIndex >= ArraySize(this.m_lookbooks) {
      return;
    };
    let lb = this.m_lookbooks[lbIndex];
    ArrayClear(m.entries);
    for e in lb.entries {
      let copy = new FHSlotEntry();
      copy.slotID = e.slotID;
      copy.slotStr = e.slotStr;
      copy.itemStr = e.itemStr;
      ArrayPush(m.entries, copy);
    };
    if !this.m_previewActive {
      this.SaveMannequins();
    };
    this.ScheduleApply(index, 0.05);
  }

  public func DeleteLookbook(lbIndex: Int32) -> Void {
    if lbIndex < 0 || lbIndex >= ArraySize(this.m_lookbooks) {
      return;
    };
    ArrayErase(this.m_lookbooks, lbIndex);
    this.SaveLookbooks();
  }

  // ---- RedFileSystem Persistence ----

  private func SerializeEntries(entries: array<ref<FHSlotEntry>>) -> String {
    let out = "";
    let i = 0;
    while i < ArraySize(entries) {
      if i > 0 {
        out += ";";
      };
      out += entries[i].slotStr + "=" + entries[i].itemStr;
      i += 1;
    };
    return out;
  }

  private func DeserializeEntries(raw: String) -> array<ref<FHSlotEntry>> {
    let out: array<ref<FHSlotEntry>>;
    if Equals(raw, "") {
      return out;
    };
    let pairs = StrSplit(raw, ";");
    for pair in pairs {
      if StrContains(pair, "=") {
        let slotStr = StrBeforeFirst(pair, "=");
        let itemStr = StrAfterFirst(pair, "=");
        let sid = TDBID.Create(slotStr);
        let iid = TDBID.Create(itemStr);
        // Gracefully skip items from removed mods
        if TDBID.IsValid(sid) && IsDefined(TweakDBInterface.GetClothingRecord(iid)) {
          let e = new FHSlotEntry();
          e.slotID = sid;
          e.slotStr = slotStr;
          e.itemStr = itemStr;
          ArrayPush(out, e);
        };
      };
    };
    return out;
  }

  private func SaveMannequins() -> Void {
    let storage = FHStorage.Get();
    if !IsDefined(storage) {
      return;
    };
    let lines: array<String>;
    for m in this.m_mannequins {
      let g = m.isMale ? "M" : "F";
      ArrayPush(lines, s"\(m.index)|\(g)|\(this.SerializeEntries(m.entries))|\(m.poseIndex)|\(m.finishIndex)");
    };
    let file = storage.GetFile("mannequins.txt");
    if IsDefined(file) {
      file.WriteLines(lines, FileSystemWriteMode.Truncate);
    };
  }

  private func LoadMannequins() -> Void {
    let storage = FHStorage.Get();
    if !IsDefined(storage) || NotEquals(storage.Exists("mannequins.txt"), FileSystemStatus.True) {
      return;
    };
    let file = storage.GetFile("mannequins.txt");
    if !IsDefined(file) {
      return;
    };
    let lines = file.ReadAsLines();
    for line in lines {
      let parts = StrSplit(line, "|");
      if ArraySize(parts) >= 3 {
        let idx = StringToInt(parts[0], -1);
        if idx >= 0 && idx < ArraySize(this.m_mannequins) {
          this.m_mannequins[idx].isMale = Equals(parts[1], "M");
          this.m_mannequins[idx].entries = this.DeserializeEntries(parts[2]);
          if ArraySize(parts) >= 4 {
            this.m_mannequins[idx].poseIndex = StringToInt(parts[3], 0);
          };
          if ArraySize(parts) >= 5 {
            this.m_mannequins[idx].finishIndex = StringToInt(parts[4], 0);
          };
        };
      };
    };
  }

  private func SaveLookbooks() -> Void {
    let storage = FHStorage.Get();
    if !IsDefined(storage) {
      return;
    };
    let lines: array<String>;
    for lb in this.m_lookbooks {
      let g = lb.isMale ? "M" : "F";
      ArrayPush(lines, s"\(lb.name)|\(g)|\(this.SerializeEntries(lb.entries))");
    };
    let file = storage.GetFile("lookbooks.txt");
    if IsDefined(file) {
      file.WriteLines(lines, FileSystemWriteMode.Truncate);
    };
  }

  private func LoadLookbooks() -> Void {
    ArrayClear(this.m_lookbooks);
    let storage = FHStorage.Get();
    if !IsDefined(storage) || NotEquals(storage.Exists("lookbooks.txt"), FileSystemStatus.True) {
      return;
    };
    let file = storage.GetFile("lookbooks.txt");
    if !IsDefined(file) {
      return;
    };
    let lines = file.ReadAsLines();
    for line in lines {
      let parts = StrSplit(line, "|");
      if ArraySize(parts) >= 3 {
        let lb = new FHLookbook();
        lb.name = parts[0];
        lb.isMale = Equals(parts[1], "M");
        lb.entries = this.DeserializeEntries(parts[2]);
        ArrayPush(this.m_lookbooks, lb);
      };
    };
  }
}
