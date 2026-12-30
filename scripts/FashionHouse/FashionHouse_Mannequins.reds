// Fashion House — 4 Player-Dressable Window Mannequins + Lookbook Storage

module FashionHouse.Mannequins
import EquipmentEx.*
import FashionHouse.Catalog.*
import FashionHouse.Storage.*
import FashionHouse.Street.*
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
  public let stanceIndex: Int32; // real pose, see FHPosePlayer (poseIndex above is only the facing angle)
  public let poser: ref<FHPosePlayer>;
  public let poseRepairs: Int32; // how often a dropped pose was put back since the model appeared
  public let finishIndex: Int32;
  public let entries: array<ref<FHSlotEntry>>;
  public let entityID: EntityID;
  public let spawned: Bool;
  public let applyToken: Int32;
  public let applyStage: Int32; // where RunApplyStage is, for the progress panel only
  public let headHeight: Float; // last logged height of the drawn head
  public let settledToken: Int32; // equals applyToken once the model is dressed and frozen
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
  public let m_attempt: Int32;

  public static func Create(sys: ref<FashionHouseSystem>, index: Int32, token: Int32, stage: Int32, opt attempt: Int32) -> ref<FHApplyMannequinCallback> {
    let cb = new FHApplyMannequinCallback();
    cb.m_sys = sys;
    cb.m_index = index;
    cb.m_token = token;
    cb.m_stage = stage;
    cb.m_attempt = attempt;
    return cb;
  }

  public func Call() -> Void {
    if IsDefined(this.m_sys) {
      this.m_sys.RunApplyStage(this.m_index, this.m_token, this.m_stage, this.m_attempt);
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
    // Leaving the game or loading a save in the normal way is not a crash
    if IsDefined(FHGuard.Get()) {
      FHGuard.Get().End();
    };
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

  public func ApplyDraftToWindow(
    index: Int32,
    isMale: Bool,
    finishIndex: Int32,
    poseIndex: Int32,
    stanceIndex: Int32,
    entries: array<ref<FHSlotEntry>>
  ) -> Void {
    let m = this.GetMannequin(index);
    if !IsDefined(m) {
      return;
    };
    m.isMale = isMale;
    m.finishIndex = finishIndex;
    m.poseIndex = poseIndex;
    m.stanceIndex = FHPosePlayer.Clamp(stanceIndex);
    m.entries = this.CloneEntries(entries);
    this.SaveMannequins();
    this.m_windowActive = true;
    this.SpawnMannequin(index);
  }

  // True once the window model is dressed, in its pose and frozen (or is not there at all)
  public func IsWindowReady(index: Int32) -> Bool {
    let m = this.GetMannequin(index);
    return !IsDefined(m) || !m.spawned || m.settledToken == m.applyToken;
  }

  // For the progress panel: how far the window model is (0 to 1), and what is happening to it
  public func GetApplyProgress(index: Int32, out text: String) -> Float {
    let m = this.GetMannequin(index);
    text = "Getting the model ready";
    if !IsDefined(m) || this.IsWindowReady(index) {
      text = "Ready";
      return 1.0;
    };
    let gi = this.GetGameInstance();
    let npc = GameInstance.FindEntityByID(gi, m.entityID) as NPCPuppet;
    if !IsDefined(npc) || m.applyStage <= 2 {
      return m.applyStage == 2 ? 0.08 : 0.03;
    };
    switch m.applyStage {
      case 10:
        let total = ArraySize(m.entries);
        let worn = 0;
        let ts = GameInstance.GetTransactionSystem(gi);
        for e in m.entries {
          if IsDefined(ts.GetItemInSlot(npc, e.slotID)) {
            worn += 1;
          };
        };
        text = "Putting on the clothes";
        let item = FHDresser.GetInstance(gi).GetCurrentItem(npc);
        if NotEquals(item, "") {
          text = s"Putting on: \(FHGuard.Get().GetName(item))";
        };
        return total == 0 ? 0.60 : 0.10 + 0.50 * Cast<Float>(worn) / Cast<Float>(total);
      case 3:
        text = "Checking that everything has arrived";
        return 0.64;
      case 9:
        text = "Fitting hats and masks";
        return 0.70;
      case 4:
      case 7:
        text = "Taking the pose";
        return 0.78;
      case 8:
        text = "Taking the pose";
        return 0.86;
    };
    text = "Finishing touches";
    return 0.95;
  }

  public func SaveLookbookFromDraft(isMale: Bool, entries: array<ref<FHSlotEntry>>, lookName: String) -> Void {
    if ArraySize(entries) == 0 {
      return;
    };
    let cleanName = lookName;
    if Equals(cleanName, "") {
      cleanName = s"Look #\(ArraySize(this.m_lookbooks) + 1)";
    };
    let lb = new FHLookbook();
    lb.name = cleanName;
    lb.isMale = isMale;
    lb.entries = this.CloneEntries(entries);
    ArrayPush(this.m_lookbooks, lb);
    this.SaveLookbooks();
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
      if this.m_windowActive {
        this.KeepMannequinsOnFloor();
      };
    };

    GameInstance.GetDelaySystem(gi).DelayCallback(FHProximityCallback.Create(this), 1.5);
  }

  // The two middle window models stood in the air (0.9.26). Their spots are where the game's own terrarium was,
  // so its invisible box probably still pushes them up. Frozen models are therefore put back on the floor directly.
  private func KeepMannequinsOnFloor() -> Void {
    let gi = this.GetGameInstance();
    let i = 0;
    while i < ArraySize(this.m_mannequins) {
      let m = this.m_mannequins[i];
      if m.spawned && m.settledToken == m.applyToken {
        let npc = GameInstance.FindEntityByID(gi, m.entityID) as NPCPuppet;
        if IsDefined(npc) && npc.IsAttached() {
          FHSlotHelper.PinToFloor(npc, this.GetMannequinPosition(i), this.GetMannequinOrientation(i), s"window \(i + 1)");
          if IsDefined(m.poser) && m.poseRepairs < 3 && m.poser.HasDropped(npc) {
            m.poseRepairs += 1;
            m.poser.LogPose(npc, s"window \(i + 1) DROPPED, putting it back (\(m.poseRepairs))");
            npc.UnsetIndividualTimeDilation(n"None");
            m.applyToken += 1;
            m.applyStage = 0;
            GameInstance.GetDelaySystem(gi).DelayCallback(FHApplyMannequinCallback.Create(this, i, m.applyToken, 4), 0.05);
          };
          let head = FHSlotHelper.GetHeadHeight(npc);
          if AbsF(head - m.headHeight) > 0.02 {
            m.headHeight = head;
            FTLog(s"[FashionHouse] Head window \(i + 1): z=\(head)");
          };
        };
      };
      i += 1;
    };
  }

  private func GetMannequinOrientation(index: Int32) -> Quaternion {
    if this.m_previewActive && this.m_previewIndex == index {
      return EulerAngles.ToQuat(this.MakeYawAngles(this.m_previewYawDeg));
    };
    return this.GetPoseOrientation(this.GetMannequin(index).poseIndex);
  }

  public func SpawnAllMannequins() -> Void {
    FHStreetService.LogReport();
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
        m.applyStage = 0;
        if IsDefined(dyn) && dyn.IsReady() && EntityID.IsDefined(m.entityID) {
          let dresser = FHDresser.GetInstance(this.GetGameInstance());
          if IsDefined(dresser) {
            dresser.Retire(m.entityID);
          } else {
            dyn.DeleteEntity(m.entityID);
          };
        };
        if IsDefined(m.poser) {
          m.poser.Clear();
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
      FHDresser.GetInstance(this.GetGameInstance()).Retire(m.entityID);
      m.spawned = false;
    };
    if IsDefined(m.poser) {
      m.poser.Clear();
    } else {
      m.poser = new FHPosePlayer();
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
    m.poseRepairs = 0;
    this.ScheduleApply(index, 0.70);
  }

  private func ScheduleApply(index: Int32, initialDelay: Float) -> Void {
    let m = this.GetMannequin(index);
    if !IsDefined(m) || !m.spawned {
      return;
    };
    m.applyToken += 1;
    m.applyStage = 0;
    let tok = m.applyToken;
    GameInstance.GetDelaySystem(this.GetGameInstance()).DelayCallback(
      FHApplyMannequinCallback.Create(this, index, tok, 1),
      initialDelay
    );
  }

  public func RunApplyStage(index: Int32, token: Int32, stage: Int32, opt attempt: Int32) -> Void {
    let m = this.GetMannequin(index);
    if !IsDefined(m) || !m.spawned || m.applyToken != token {
      return;
    };
    m.applyStage = stage;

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
      FHPosePlayer.StopNoticing(npc);
      let finishApp = FashionHouseSystem.GetFinishCName(m.finishIndex);
      if NotEquals(npc.GetCurrentAppearanceName(), finishApp) {
        npc.PrefetchAppearanceChange(finishApp);
        npc.ScheduleAppearanceChange(finishApp);
      };
      ds.DelayCallback(FHApplyMannequinCallback.Create(this, index, token, 2), 0.35);
      return;
    };

    let slots: array<TweakDBID>;
    let items: array<String>;
    for e in m.entries {
      ArrayPush(slots, e.slotID);
      ArrayPush(items, e.itemStr);
    };
    let dresser = FHDresser.GetInstance(gi);

    // Stage 2: the third-person item, before any clothes. No time limit here: the dresser itself decides when to go on without
    if stage == 2 {
      if !dresser.WearThirdPerson(npc) {
        ds.DelayCallback(FHApplyMannequinCallback.Create(this, index, token, 2, attempt + 1), 0.10);
        return;
      };
      dresser.Begin(npc);
      ds.DelayCallback(FHApplyMannequinCallback.Create(this, index, token, 10, 1), 0.10);
      return;
    };

    // Stage 10: the clothes, one step every 0.1 s
    if stage == 10 {
      if !dresser.Step(npc, slots, items) && attempt < 900 {
        ds.DelayCallback(FHApplyMannequinCallback.Create(this, index, token, 10, attempt + 1), 0.10);
        return;
      };
      ds.DelayCallback(FHApplyMannequinCallback.Create(this, index, token, 3, 1), 0.10);
      return;
    };

    // Stage 9: modded headgear, one at a time
    if stage == 9 {
      if !dresser.Fit(npc, slots, items) && attempt < 300 {
        ds.DelayCallback(FHApplyMannequinCallback.Create(this, index, token, 9, attempt + 1), 0.10);
        return;
      };
      let changed = false;
      for e in m.entries {
        if !FHDresser.IsOldStyleHat(e.itemStr) && FHSlotHelper.ShowHeadgear(npc, e.itemStr, true) {
          changed = true;
        };
      };
      // Short pause so the last garment is drawn before freezing; longer if a hat has to load its other version
      ds.DelayCallback(FHApplyMannequinCallback.Create(this, index, token, 4, 1), changed ? 1.00 : 0.35);
      return;
    };

    if stage == 3 {
      // Leave the model unfrozen and wait (up to 10 s) until every garment has arrived.
      // Do not remove and re-add here: that may cancel a garment that is still loading
      let waiting = false;
      for e in m.entries {
        if dresser.IsExpected(npc, e.itemStr) && !IsDefined(ts.GetItemInSlot(npc, e.slotID)) {
          waiting = true;
        };
      };
      if !waiting {
        let fitter = FHHeadFitter.GetInstance(gi);
        for e in m.entries {
          if fitter.IsWaiting(npc, e.slotID, e.itemStr) {
            waiting = true;
          };
        };
      };
      if waiting && attempt < 40 {
        ds.DelayCallback(FHApplyMannequinCallback.Create(this, index, token, 3, attempt + 1), 0.25);
      } else {
        ds.DelayCallback(FHApplyMannequinCallback.Create(this, index, token, 9, 1), 0.05);
      };
      return;
    };

    let stance = FHPosePlayer.GetAnim(m.stanceIndex, m.isMale);
    if stage == 4 && NotEquals(stance, n"None") && IsDefined(m.poser) {
      if m.poser.IsHolding(npc, stance) {
        ds.DelayCallback(FHApplyMannequinCallback.Create(this, index, token, 5), 0.20);
        return;
      };
      m.poser.Prepare(npc, this.GetMannequinPosition(index), this.GetMannequinOrientation(index));
      ds.DelayCallback(FHApplyMannequinCallback.Create(this, index, token, 7, 1), 0.15);
      return;
    };

    // Stage 7: tell the model to take the pose, as soon as the invisible pose holder is there
    if stage == 7 {
      if m.poser.Play(npc, stance) {
        ds.DelayCallback(FHApplyMannequinCallback.Create(this, index, token, 8), 0.60);
      } else if attempt < 30 {
        ds.DelayCallback(FHApplyMannequinCallback.Create(this, index, token, 7, attempt + 1), 0.10);
      } else {
        FTLog(s"[FashionHouse] Pose window \(index + 1): the pose holder did not appear");
        ds.DelayCallback(FHApplyMannequinCallback.Create(this, index, token, 5), 0.10);
      };
      return;
    };

    if stage == 8 {
      m.poser.Repeat(npc);
      ds.DelayCallback(FHApplyMannequinCallback.Create(this, index, token, 5), 1.20);
      return;
    };

    if stage == 4 {
      let angles: EulerAngles;
      if this.m_previewActive && this.m_previewIndex == index {
        angles = this.MakeYawAngles(this.m_previewYawDeg);
      } else {
        angles = Quaternion.ToEulerAngles(this.GetPoseOrientation(m.poseIndex));
      };
      FHSlotHelper.PutOnFloor(npc, this.GetMannequinPosition(index), angles, s"window \(index + 1)");
      ds.DelayCallback(FHApplyMannequinCallback.Create(this, index, token, 5), 0.20);
      return;
    };

    if stage == 5 {
      FHSlotHelper.LogFloor(npc, this.GetMannequinPosition(index), s"window \(index + 1)");
      if NotEquals(stance, n"None") && IsDefined(m.poser) {
        m.poser.LogPose(npc, s"window \(index + 1)");
      };
      for e in m.entries {
        FHSlotHelper.LogParts(npc, e.itemStr);
      };
      // Freeze completely motionless like a display mannequin
      if NotEquals(stance, n"None") && IsDefined(m.poser) {
        m.poser.Freeze(npc, n"FashionHouseMannequin");
      } else {
        npc.SetIndividualTimeDilation(n"FashionHouseMannequin", 0.0001);
      };
      ds.DelayCallback(FHApplyMannequinCallback.Create(this, index, token, 6), 0.10);
      return;
    };

    if stage == 6 {
      // Now that nothing can move it any more, set it exactly on the floor. TickProximity keeps checking
      m.settledToken = token;
      if NotEquals(stance, n"None") && IsDefined(m.poser) {
        m.poser.Remember(npc);
      };
      FHSlotHelper.PinToFloor(npc, this.GetMannequinPosition(index), this.GetMannequinOrientation(index), s"window \(index + 1)");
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
      m.applyToken += 1;
      m.applyStage = 0;
      GameInstance.GetDelaySystem(gi).DelayCallback(FHApplyMannequinCallback.Create(this, index, m.applyToken, 2), 0.05);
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
      m.applyToken += 1;
      m.applyStage = 0;
      GameInstance.GetDelaySystem(gi).DelayCallback(FHApplyMannequinCallback.Create(this, index, m.applyToken, 2), 0.05);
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
    let rigChanged = NotEquals(m.isMale, lb.isMale);
    m.isMale = lb.isMale;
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
    if rigChanged {
      this.SpawnMannequin(index);
    } else {
      this.ScheduleApply(index, 0.05);
    };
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
      ArrayPush(lines, s"\(m.index)|\(g)|\(this.SerializeEntries(m.entries))|\(m.poseIndex)|\(m.finishIndex)|\(m.stanceIndex)");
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
          if ArraySize(parts) >= 6 {
            this.m_mannequins[idx].stanceIndex = FHPosePlayer.Clamp(StringToInt(parts[5], 0));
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
