// Fashion House: real poses for the mannequins (0.9.32)
// The poses are the game's own (photo mode, and two standing animations). Our small "fh_poses" file lists them.
// It is spawned invisibly on the model's spot, the model is told to use it, and is frozen a moment later.

module FashionHouse.Mannequins

public class FHPosePlayer extends IScriptable {
  private let m_deviceID: EntityID;
  private let m_anim: CName;

  // Pose 0 is the model's normal stance and uses none of this
  public static func GetCount() -> Int32 { return 11; }

  public static func GetName(pose: Int32) -> String {
    switch pose {
      case 1: return "RELAXED";
      case 2: return "HAND ON HIP";
      case 3: return "HANDS ON HIPS";
      case 4: return "ARMS CROSSED";
      case 5: return "ARMS CROSSED 2";
      case 6: return "HANDS BEHIND";
      case 7: return "HANDS IN FRONT";
      case 8: return "CATWALK";
      case 9: return "OPEN ARMS";
      case 10: return "CASUAL";
    };
    return "NATURAL";
  }

  // The same pose can have a different number for men and women. Names must be in build_poses.py too
  public static func GetAnim(pose: Int32, isMale: Bool) -> CName {
    switch pose {
      case 1: return n"idle_stand_01";
      case 2: return n"stand__rh_on_hip__01";
      case 3: return n"stand__2h_on_hip__01";
      case 4: return isMale ? n"idle_stand_03" : n"idle_stand_05";
      case 5: return isMale ? n"idle_stand_04" : n"idle_stand_06";
      case 6: return n"idle_stand_08";
      case 7: return n"idle_stand_09";
      case 8: return n"idle_posing_01";
      case 9: return n"idle_posing_02";
      case 10: return isMale ? n"idle_stand_06" : n"idle_stand_04";
    };
    return n"None";
  }

  public static func Clamp(pose: Int32) -> Int32 {
    return (pose < 0 || pose >= FHPosePlayer.GetCount()) ? 0 : pose;
  }

  // Step 1: put the invisible pose holder on the spot, unless it is there already
  public func Prepare(npc: ref<NPCPuppet>, pos: Vector4, rot: Quaternion) -> Void {
    if EntityID.IsDefined(this.m_deviceID) && IsDefined(GameInstance.FindEntityByID(npc.GetGame(), this.m_deviceID)) {
      return;
    };
    this.Clear();
    let dyn = GameInstance.GetDynamicEntitySystem();
    if !IsDefined(dyn) || !dyn.IsReady() {
      return;
    };
    let spec = new DynamicEntitySpec();
    spec.templatePath = r"fashion_house\\props\\fh_poses.ent";
    spec.position = pos;
    spec.orientation = rot;
    spec.persistState = false;
    spec.persistSpawn = false;
    spec.alwaysSpawned = false;
    spec.spawnInView = true;
    spec.tags = [n"FashionHousePose"];
    this.m_deviceID = dyn.CreateEntity(spec);
  }

  // Step 2: true once the model has been told to take the pose. False = holder not there yet, try again
  public func Play(npc: ref<NPCPuppet>, anim: CName) -> Bool {
    let holder = GameInstance.FindEntityByID(npc.GetGame(), this.m_deviceID) as GameObject;
    if !IsDefined(holder) || !holder.IsAttached() {
      return false;
    };
    let ws = GameInstance.GetWorkspotSystem(npc.GetGame());
    if ws.IsActorInWorkspot(npc) {
      // Changing from one pose to another inside the holder was late by a second or more (log, 0.9.32). Leave first
      ws.StopInDevice(npc);
      return false;
    };
    ws.PlayInDeviceSimple(holder, npc, false, n"fh_poses", n"None", n"None", 0.0, WorkspotSlidingBehaviour.DontPlayAtResourcePosition);
    ws.SendJumpToAnimEnt(npc, anim, true);
    this.m_anim = anim;
    return true;
  }

  // Step 3: ask again, in case the animations were still loading the first time
  public func Repeat(npc: ref<NPCPuppet>) -> Void {
    GameInstance.GetWorkspotSystem(npc.GetGame()).SendJumpToAnimEnt(npc, this.m_anim, true);
  }

  // Step 4: hold still. While the model uses the holder, the game keeps moving it, frozen or not (0.9.32).
  // So it leaves the holder and is stopped completely in the same moment, before it can change its pose
  public func Freeze(npc: ref<NPCPuppet>, reason: CName) -> Void {
    let ws = GameInstance.GetWorkspotSystem(npc.GetGame());
    if ws.IsActorInWorkspot(npc) {
      ws.StopInDevice(npc);
    };
    npc.SetIndividualTimeDilation(reason, 0.0);
  }

  // Turns only the drawn body, so it works on a frozen model
  public static func Face(npc: ref<NPCPuppet>, yawDeg: Float) -> Void {
    let root = npc.FindComponentByName(n"root") as IPlacedComponent;
    if !IsDefined(root) {
      FTLog("[FashionHouse] Turn: the model has no root part");
      return;
    };
    let e: EulerAngles;
    e.Yaw = AngleNormalize180(yawDeg - npc.GetWorldYaw());
    root.SetLocalOrientation(EulerAngles.ToQuat(e));
    FTLog(s"[FashionHouse] Turn: wanted=\(yawDeg) model=\(npc.GetWorldYaw()) turned by=\(e.Yaw)");
  }

  public func Clear() -> Void {
    this.m_anim = n"None";
    let dyn = GameInstance.GetDynamicEntitySystem();
    if EntityID.IsDefined(this.m_deviceID) && IsDefined(dyn) && dyn.IsReady() {
      dyn.DeleteEntity(this.m_deviceID);
    };
    let none: EntityID;
    this.m_deviceID = none;
  }

  // Log only: where the hands are compared with the feet, to tell from the log whether the pose was really taken
  public func LogPose(npc: ref<NPCPuppet>, label: String) -> Void {
    let holder = GameInstance.FindEntityByID(npc.GetGame(), this.m_deviceID);
    let inPose = GameInstance.GetWorkspotSystem(npc.GetGame()).IsActorInWorkspot(npc);
    FTLog(s"[FashionHouse] Pose \(label): \(NameToString(this.m_anim)) holder=\(IsDefined(holder)) active=\(inPose) right=\(this.GetHand(npc, n"WeaponRight")) left=\(this.GetHand(npc, n"WeaponLeft"))");
  }

  private func GetHand(npc: ref<NPCPuppet>, slot: CName) -> String {
    let t: WorldTransform;
    let slots = npc.GetSlotComponent();
    if !IsDefined(slots) || !slots.GetSlotTransform(slot, t) {
      return "-";
    };
    let d = WorldPosition.ToVector4(WorldTransform.GetWorldPosition(t)) - npc.GetWorldPosition();
    return s"(\(d.X), \(d.Y), \(d.Z))";
  }
}
