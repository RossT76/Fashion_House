// Fashion House: real poses for the mannequins (0.9.32)
// The poses are the game's own (photo mode, and three standing animations). Our small "fh_poses" file lists them.
// It is spawned invisibly on the model's spot, the model is told to use it, and is frozen a moment later.

module FashionHouse.Mannequins

public class FHPosePlayer extends IScriptable {
  private let m_deviceID: EntityID;
  private let m_anim: CName;
  private let m_hasHands: Bool;
  private let m_right: Vector4;
  private let m_left: Vector4;

  // A mannequin is still a person to the game: an opening door, noise or V nearby makes it look round, which breaks
  // its pose even when frozen (0.9.33). Without these two parts it notices nothing
  public static func StopNoticing(npc: ref<NPCPuppet>) -> Void {
    let reactions = npc.GetStimReactionComponent();
    if IsDefined(reactions) {
      reactions.Toggle(false);
    };
    let senses = npc.GetSensesComponent();
    if IsDefined(senses) {
      senses.Toggle(false);
    };
    // The game stops working out the body of people who are out of view, and starts it afresh when they come back.
    // A frozen model then stands in its normal stance again (0.9.35: seen on leaving the shop). So: always in view
    GameObject.ToggleForcedVisibilityInAnimSystemEvent(npc, n"FashionHouse", true);
  }

  // Pose 0 is the model's normal stance. It uses the holder too: without it the game keeps the feet planted when the
  // body is turned, which crossed the legs (0.9.37)
  public static func GetCount() -> Int32 { return 31; }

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
      case 11: return "THINKING";
      case 12: return "HAND AT WAIST";
      case 13: return "POISED";
      case 14: return "HAND ON HEART";
      case 15: return "WIDE STANCE";
      case 16: return "LEGS CROSSED";
      case 17: return "WALKING";
      case 18: return "SIDE STRIDE";
      case 19: return "LOOKING OUT";
      case 20: return "VOGUE";
      case 21: return "HAND TO HEAD";
      case 22: return "HAND TO TEMPLE";
      case 23: return "ARM UP";
      case 24: return "ARMS OVERHEAD";
      case 25: return "TWIRL";
      case 26: return "DANCING";
      case 27: return "POINTING";
      case 28: return "HAND UP";
      case 29: return "SALUTE";
      case 30: return "KNEELING";
    };
    return "NATURAL";
  }

  // The same pose can have a different number for men and women. Names must be in build_poses.py too
  public static func GetAnim(pose: Int32, isMale: Bool) -> CName {
    switch pose {
      case 1: return n"fh_stand_01";
      case 2: return n"fh_hand_on_hip";
      case 3: return n"fh_hands_on_hips";
      case 4: return isMale ? n"fh_stand_03" : n"fh_stand_05";
      case 5: return isMale ? n"fh_stand_04" : n"fh_stand_06";
      case 6: return n"fh_stand_08";
      case 7: return n"fh_stand_09";
      case 8: return n"fh_posing_01";
      case 9: return n"fh_posing_02";
      case 10: return isMale ? n"fh_stand_06" : n"fh_stand_04";
      case 11: return n"fh_thinking";
      case 12: return n"fh_hand_at_waist";
      case 13: return n"fh_poised";
      case 14: return n"fh_hand_on_heart";
      case 15: return n"fh_wide_stance";
      case 16: return n"fh_legs_crossed";
      case 17: return n"fh_walking";
      case 18: return n"fh_side_stride";
      case 19: return n"fh_looking_out";
      case 20: return n"fh_vogue";
      case 21: return n"fh_hand_to_head";
      case 22: return n"fh_hand_to_temple";
      case 23: return n"fh_arm_up";
      case 24: return n"fh_arms_overhead";
      case 25: return n"fh_twirl";
      case 26: return n"fh_dancing";
      case 27: return n"fh_pointing";
      case 28: return n"fh_hand_up";
      case 29: return n"fh_salute";
      case 30: return n"fh_kneeling";
    };
    return n"fh_natural";
  }

  public static func Clamp(pose: Int32) -> Int32 {
    return (pose < 0 || pose >= FHPosePlayer.GetCount()) ? 0 : pose;
  }

  // The model already stands in this pose, for example when only a garment changes
  public func IsHolding(npc: ref<NPCPuppet>, anim: CName) -> Bool {
    return Equals(this.m_anim, anim) && GameInstance.GetWorkspotSystem(npc.GetGame()).IsActorInWorkspot(npc);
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

  // Step 4: hold still. The model stays in the holder for good. 0.9.33 to 0.9.37 took it out at this moment, and the
  // pose was then lost whenever the game started the body afresh. The poses themselves have no movement in them
  public func Freeze(npc: ref<NPCPuppet>, reason: CName) -> Void {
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
  }

  // Remember where the hands are once the model is frozen
  public func Remember(npc: ref<NPCPuppet>) -> Void {
    this.m_hasHands = this.GetHandOffset(npc, n"WeaponRight", this.m_right) && this.GetHandOffset(npc, n"WeaponLeft", this.m_left);
  }

  // True if a hand is more than 6 cm from where it was: something made the model drop its pose
  public func HasDropped(npc: ref<NPCPuppet>) -> Bool {
    let right: Vector4;
    let left: Vector4;
    if !this.m_hasHands || !this.GetHandOffset(npc, n"WeaponRight", right) || !this.GetHandOffset(npc, n"WeaponLeft", left) {
      return false;
    };
    return Vector4.Distance(right, this.m_right) > 0.06 || Vector4.Distance(left, this.m_left) > 0.06;
  }

  private func GetHandOffset(npc: ref<NPCPuppet>, slot: CName, out offset: Vector4) -> Bool {
    let t: WorldTransform;
    let slots = npc.GetSlotComponent();
    if !IsDefined(slots) || !slots.GetSlotTransform(slot, t) {
      return false;
    };
    offset = WorldPosition.ToVector4(WorldTransform.GetWorldPosition(t)) - npc.GetWorldPosition();
    return true;
  }

  public func Clear() -> Void {
    this.m_hasHands = false;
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
    let d: Vector4;
    if !this.GetHandOffset(npc, slot, d) {
      return "-";
    };
    return s"(\(d.X), \(d.Y), \(d.Z))";
  }
}
