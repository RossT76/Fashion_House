// Fashion House — Idempotent EquipmentEx NPC Slot Registration & Two-Tier Category Helpers
// Uses module EquipmentEx so ExtraSlotConfig is directly accessible (same pattern as EquipmentEx_NPCs.reds).

module EquipmentEx
import FashionHouse.Storage.*
import RedFileSystem.*

public class RegisterFHOutfitSlotsToNPCs extends ScriptableTweak {
  private func EnsureMannequinSlots(batch: ref<TweakDBBatch>, charID: TweakDBID) -> Void {
    let characterSlots = TweakDBInterface.GetForeignKeyArray(charID + t".attachmentSlots");
    let modified = false;

    let baseSlots: array<TweakDBID>;
    ArrayPush(baseSlots, t"AttachmentSlots.Head");
    ArrayPush(baseSlots, t"AttachmentSlots.Eyes");
    ArrayPush(baseSlots, t"AttachmentSlots.Chest");
    ArrayPush(baseSlots, t"AttachmentSlots.Torso");
    ArrayPush(baseSlots, t"AttachmentSlots.Legs");
    ArrayPush(baseSlots, t"AttachmentSlots.Feet");
    ArrayPush(baseSlots, t"AttachmentSlots.Outfit");
    ArrayPush(baseSlots, t"AttachmentSlots.TppHead");
    for bs in baseSlots {
      if !ArrayContains(characterSlots, bs) {
        ArrayPush(characterSlots, bs);
        modified = true;
      };
    };

    let outfitSlots = OutfitConfig.OutfitSlots();
    for outfitSlot in outfitSlots {
      if !ArrayContains(characterSlots, outfitSlot.slotID) {
        ArrayPush(characterSlots, outfitSlot.slotID);
        modified = true;
      };
    };

    if modified {
      batch.SetFlat(charID + t".attachmentSlots", characterSlots);
      batch.UpdateRecord(charID);
    };
  }

  protected func OnApply() -> Void {
    let outfitSlots = OutfitConfig.OutfitSlots();
    if ArraySize(outfitSlots) == 0 {
      return;
    };

    let batch = TweakDBManager.StartBatch();

    // Unconditionally register all EquipmentEx + base clothing slots on our custom mannequins
    // (Crowd base records like Character.NightlifeWoman do not include AttachmentSlots.Chest!)
    this.EnsureMannequinSlots(batch, t"Character.FashionHouse_Mannequin_Female");
    this.EnsureMannequinSlots(batch, t"Character.FashionHouse_Mannequin_Male");

    for record in TweakDBInterface.GetRecords(n"Character_Record") {
      let character = record as Character_Record;
      if IsDefined(character) {
        let cid = character.GetID();
        if NotEquals(cid, t"Character.FashionHouse_Mannequin_Female")
        && NotEquals(cid, t"Character.FashionHouse_Mannequin_Male") {
          let characterSlots = TweakDBInterface.GetForeignKeyArray(cid + t".attachmentSlots");
          if ArrayContains(characterSlots, t"AttachmentSlots.Chest") {
            let modified = false;
            for outfitSlot in outfitSlots {
              if !ArrayContains(characterSlots, outfitSlot.slotID) {
                ArrayPush(characterSlots, outfitSlot.slotID);
                modified = true;
              };
            };
            if modified {
              batch.SetFlat(cid + t".attachmentSlots", characterSlots);
              batch.UpdateRecord(cid);
            };
          };
        };
      };
    };
    batch.Commit();
  }
}

public abstract class FHSlotHelper {
  // A new model spawns while the old one may still stand in the same place, and the game can push it upwards.
  // Put it back on its spot shortly before freezing it.
  public static func PutOnFloor(npc: ref<NPCPuppet>, pos: Vector4, angles: EulerAngles, label: String) -> Void {
    let now = npc.GetWorldPosition();
    FTLog(s"[FashionHouse] Floor \(label) before: z=\(now.Z) wanted=\(pos.Z) off=\(Vector4.Distance(now, pos))");
    GameInstance.GetTeleportationFacility(npc.GetGame()).Teleport(npc, pos, angles);
  }

  // Sets the position directly (no teleport, no physics). Only for frozen models
  public static func PinToFloor(npc: ref<NPCPuppet>, pos: Vector4, rot: Quaternion, label: String) -> Void {
    let now = npc.GetWorldPosition();
    let off = Vector4.Distance(now, pos);
    if off > 0.01 {
      FTLog(s"[FashionHouse] Floor \(label) pinned: z=\(now.Z) wanted=\(pos.Z) off=\(off)");
    };
    let transform: WorldTransform;
    WorldTransform.SetPosition(transform, pos);
    WorldTransform.SetOrientation(transform, rot);
    npc.SetWorldTransform(transform);
  }

  public static func LogFloor(npc: ref<NPCPuppet>, pos: Vector4, label: String) -> Void {
    let now = npc.GetWorldPosition();
    FTLog(s"[FashionHouse] Floor \(label) after: z=\(now.Z) wanted=\(pos.Z) off=\(Vector4.Distance(now, pos))");
  }

  // Log only: the drawn parts with a modded item, whether they are switched on, and which model file each one uses (as a number)
  public static func LogParts(npc: ref<NPCPuppet>, itemStr: String) -> Void {
    let rec = TweakDBInterface.GetClothingRecord(TDBID.Create(itemStr));
    if !IsDefined(rec) || !StrContains(NameToString(rec.AppearanceName()), "!") {
      return;
    };
    let list = "";
    let count = 0;
    for c in npc.GetComponents() {
      if IsDefined(c) && (c.IsA(n"entSkinnedMeshComponent") || c.IsA(n"entGarmentSkinnedMeshComponent")) {
        list += " " + NameToString(c.GetName()) + (c.IsEnabled() ? "" : "(off)");
        let skinned = c as entSkinnedMeshComponent;
        if IsDefined(skinned) {
          list += s"=\(ResourceAsyncRef.GetHash(skinned.mesh))";
        };
        count += 1;
      };
    };
    FTLog(s"[FashionHouse] Parts with \(itemStr): \(count) -\(list)");
  }

  // How high the head is drawn. The model's own position stayed on the floor while its body looked raised (0.9.27)
  public static func GetHeadHeight(npc: ref<NPCPuppet>) -> Float {
    let head: WorldTransform;
    let slots = npc.GetSlotComponent();
    if IsDefined(slots) && slots.GetSlotTransform(n"Head", head) {
      return WorldPosition.GetZ(WorldTransform.GetWorldPosition(head));
    };
    return 0.0;
  }

  // Hats, masks and glasses come in a first-person version (fully hidden) and a third-person version.
  // Mannequins seem to get the hidden one, so switch to the third-person one. Returns true if anything changed.
  public static func ShowHeadgear(npc: ref<NPCPuppet>, itemStr: String, log: Bool) -> Bool {
    let tid = TDBID.Create(itemStr);
    let rec = TweakDBInterface.GetClothingRecord(tid);
    if !IsDefined(rec) {
      return false;
    };
    if StrContains(NameToString(rec.AppearanceName()), "!") {
      return false; // ArchiveXL dynamic item: FHDresser.Fit does those, one at a time
    };
    if !rec.UseHeadgearGarmentAggregator() {
      return false;
    };
    let ts = GameInstance.GetTransactionSystem(npc.GetGame());
    let itemID = ItemID.FromTDBID(tid);
    let current = NameToString(ts.GetItemAppearance(npc, itemID));
    let base = NameToString(rec.AppearanceName());
    let wanted = "";
    if StrContains(current, "TPP") {
      wanted = "";
    } else if StrContains(current, "FPP") {
      wanted = StrReplace(current, "FPP", "TPP");
    } else {
      // The game did not say which version it picked: build the full name, e.g. h1_cap_05_basic_02_&Female&TPP&Bald
      wanted = base + "&" + NameToString(npc.GetResolvedGenderName()) + "&TPP";
      if rec.AppearanceSuffixesContains(TweakDBInterface.GetItemsFactoryAppearanceSuffixBaseRecord(t"itemsFactoryAppearanceSuffix.HairType")) {
        wanted += "&Bald";
      };
    };
    if log {
      FTLog(s"[FashionHouse] Headgear item=\(itemStr) current=\(current) wanted=\(wanted)");
    };
    if Equals(wanted, "") {
      return false;
    };
    ts.ChangeItemAppearanceByName(npc, itemID, StringToName(wanted));
    return true;
  }

  public static func GetCategoryName(cat: Int32) -> String {
    switch cat {
      // Primary row (0..7)
      case 0:  return "ALL";
      case 1:  return "HEAD";
      case 2:  return "TORSO IN";
      case 3:  return "TORSO MID";
      case 4:  return "TORSO OUT";
      case 5:  return "LEGS MID";
      case 6:  return "LEGS OUT";
      case 7:  return "FEET";
      // Expanded row A (8..15)
      case 8:  return "MASK";
      case 9:  return "GLASSES";
      case 10: return "WREATH";
      case 11: return "TORSO UND";
      case 12: return "TORSO AUX";
      case 13: return "LEGS IN";
      case 14: return "BODY UND";
      case 15: return "BODY MID";
      // Expanded row B (16..22)
      case 16: return "BODY OUT";
      case 17: return "NECK";
      case 18: return "EARS";
      case 19: return "HANDS";
      case 20: return "WRISTS";
      case 21: return "WAIST/BCK";
      case 22: return "OTHER";
    };
    return "ALL";
  }

  public static func GetAllOutfitSlotIDs() -> array<TweakDBID> {
    let result: array<TweakDBID>;
    let outfitSlots = OutfitConfig.OutfitSlots();
    for s in outfitSlots {
      ArrayPush(result, s.slotID);
    };
    return result;
  }

  public static func IsCommonSlot(slotID: TweakDBID) -> Bool {
    let s = UTF8StrLower(FHSlotHelper.GetSlotShortName(slotID));
    return Equals(s, "head")
      || Equals(s, "mask") || Equals(s, "face")
      || Equals(s, "glasses") || Equals(s, "eyes")
      || Equals(s, "wreath")
      || Equals(s, "torsounder") || Equals(s, "torsoinner") || Equals(s, "torsomiddle")
      || Equals(s, "torsoouter") || Equals(s, "torsoaux")
      || Equals(s, "legsinner") || Equals(s, "legsmiddle") || Equals(s, "legsouter")
      || Equals(s, "feet")
      || Equals(s, "bodyunder") || Equals(s, "bodymiddle") || Equals(s, "bodyouter");
  }

  public static func GetCommonOutfitSlotIDs() -> array<TweakDBID> {
    let result: array<TweakDBID>;
    let outfitSlots = OutfitConfig.OutfitSlots();
    for s in outfitSlots {
      if FHSlotHelper.IsCommonSlot(s.slotID) {
        ArrayPush(result, s.slotID);
      };
    };
    return result;
  }

  public static func GetSlotShortName(slotID: TweakDBID) -> String {
    let s = TDBID.ToStringDEBUG(slotID);
    if StrBeginsWith(s, "OutfitSlots.") {
      return StrAfterFirst(s, "OutfitSlots.");
    };
    if StrBeginsWith(s, "AttachmentSlots.") {
      return StrAfterFirst(s, "AttachmentSlots.");
    };
    return s;
  }

  public static func GetCategoryForSlot(slotID: TweakDBID) -> Int32 {
    let s = UTF8StrLower(FHSlotHelper.GetSlotShortName(slotID));

    // Head & Face
    if Equals(s, "head") || StrContains(s, "balaclava") { return 1; };
    if StrContains(s, "mask") || Equals(s, "face") { return 8; };
    if StrContains(s, "glasses") || Equals(s, "eyes") { return 9; };
    if StrContains(s, "wreath") { return 10; };

    // Torso layers
    if StrContains(s, "torsounder") { return 11; };
    if StrContains(s, "torsoinner") || Equals(s, "chest") { return 2; };
    if StrContains(s, "torsomiddle") || Equals(s, "torso") { return 3; };
    if StrContains(s, "torsoouter") { return 4; };
    if StrContains(s, "torsoaux") { return 12; };

    // Legs layers
    if StrContains(s, "legsinner") || StrContains(s, "underwearbottom") { return 13; };
    if StrContains(s, "legsmiddle") || Equals(s, "legs") { return 5; };
    if StrContains(s, "legsouter") { return 6; };

    // Feet
    if Equals(s, "feet") || StrContains(s, "toe") { return 7; };

    // Full Body layers
    if StrContains(s, "bodyunder") || StrContains(s, "underweartop") { return 14; };
    if StrContains(s, "bodymiddle") { return 15; };
    if StrContains(s, "bodyouter") || Equals(s, "outfit") { return 16; };

    // Accessories
    if StrContains(s, "neck") { return 17; };
    if StrContains(s, "ear") { return 18; };
    if StrContains(s, "hand") || StrContains(s, "finger") { return 19; };
    if StrContains(s, "wrist") || StrContains(s, "elbow") { return 20; };
    if StrContains(s, "waist") || StrContains(s, "back") || StrContains(s, "shoulder")
    || StrContains(s, "thigh") || StrContains(s, "knee") || StrContains(s, "ankle") {
      return 21;
    };

    return 22;
  }
}

// Puts clothes on the mannequins. Everything that makes the game load a modded garment goes through one gate, shared by the
// preview and all four window models: the invisible third-person item, each modded garment, and switching modded headgear.
// The gate opens again only when the last one has arrived and settled. The game's own clothes go on together.
// Crash of 30 Dec 13:35: ten items at once, and ArchiveXL passed on a model name it had not filled in yet
// ("...turtleneck_{gender}_{body}.mesh failed to load ... will crash the game when used")
public class FHDresserTick extends DelayCallback {
  public let m_dresser: wref<FHDresser>;

  public static func Create(dresser: ref<FHDresser>) -> ref<FHDresserTick> {
    let cb = new FHDresserTick();
    cb.m_dresser = dresser;
    return cb;
  }

  public func Call() -> Void {
    if IsDefined(this.m_dresser) {
      this.m_dresser.Tick();
    };
  }
}

public class FHDresser extends ScriptableSystem {
  private let m_busy: Bool;           // the gate is closed
  private let m_busyID: EntityID;
  private let m_busyNPC: wref<NPCPuppet>;
  private let m_busySlot: TweakDBID;
  private let m_busyItem: String;
  private let m_age: Float;           // seconds since the gate closed. Counted in ticks, so a paused game does not count
  private let m_done: Bool;           // arrived (or given up): only settling now
  private let m_settle: Float;        // seconds left to settle
  private let m_cancelled: Bool;
  private let m_stuck: Bool;          // something never stopped loading: no more modded clothes this session
  private let m_tries: array<String>;
  private let m_fresh: array<String>; // models whose unwanted clothes still have to come off
  private let m_ready: array<String>; // models that have the third-person item (or will never get it)
  private let m_fitted: array<String>;
  private let m_retired: array<EntityID>; // models to delete as soon as nothing is loading on them

  public static func GetInstance(gi: GameInstance) -> ref<FHDresser> {
    return GameInstance.GetScriptableSystemsContainer(gi).Get(n"EquipmentEx.FHDresser") as FHDresser;
  }

  public static func ThirdPersonItem() -> String {
    return "Items.FashionHouse_ThirdPerson";
  }

  // Anything that does not use the game's own clothing files counts as modded
  public static func IsModded(rec: ref<Clothing_Record>) -> Bool {
    let entity = NameToString(rec.EntityName());
    return StrContains(NameToString(rec.AppearanceName()), "!") || !StrBeginsWith(entity, "player_") || !StrContains(entity, "_item");
  }

  // Modded headgear made without ArchiveXL's dynamic names
  public static func IsOldStyleHat(itemStr: String) -> Bool {
    let rec = TweakDBInterface.GetClothingRecord(TDBID.Create(itemStr));
    return IsDefined(rec) && FHDresser.IsModded(rec) && rec.UseHeadgearGarmentAggregator() && !StrContains(NameToString(rec.AppearanceName()), "!");
  }

  private func Key(npc: ref<NPCPuppet>, itemStr: String) -> String {
    return s"\(EntityID.GetHash(npc.GetEntityID()))/" + itemStr;
  }

  private func Count(list: array<String>, key: String) -> Int32 {
    let n = 0;
    for k in list {
      if Equals(k, key) {
        n += 1;
      };
    };
    return n;
  }

  private func Without(list: array<String>, prefix: String) -> array<String> {
    let kept: array<String>;
    for k in list {
      if !StrBeginsWith(k, prefix) {
        ArrayPush(kept, k);
      };
    };
    return kept;
  }

  private func Wears(npc: ref<NPCPuppet>, slotID: TweakDBID, itemStr: String) -> Bool {
    let obj = GameInstance.GetTransactionSystem(npc.GetGame()).GetItemInSlot(npc, slotID);
    return IsDefined(obj) && Equals(ItemID.GetTDBID(obj.GetItemID()), TDBID.Create(itemStr));
  }

  private func IsMine(npc: ref<NPCPuppet>) -> Bool {
    return this.m_busy && Equals(this.m_busyID, npc.GetEntityID());
  }

  // ---- The gate ----

  // Closes the gate and writes down what is about to load, before it does. If the game crashes, the note is still there
  private func Close(npc: ref<NPCPuppet>, slotID: TweakDBID, itemStr: String, settleOnly: Float) -> Void {
    FHGuard.Get().Begin(itemStr);
    this.m_busy = true;
    this.m_busyNPC = npc;
    this.m_busyID = npc.GetEntityID();
    this.m_busySlot = slotID;
    this.m_busyItem = itemStr;
    this.m_age = 0.0;
    this.m_done = settleOnly > 0.0;
    this.m_settle = settleOnly;
    this.m_cancelled = false;
    this.Schedule();
  }

  private func Schedule() -> Void {
    GameInstance.GetDelaySystem(this.GetGameInstance()).DelayCallback(FHDresserTick.Create(this), 0.10, false);
  }

  private func Finish(settle: Float) -> Void {
    this.m_done = true;
    this.m_settle = settle;
  }

  public func Tick() -> Void {
    if !this.m_busy {
      return;
    };
    this.m_age += 0.10;
    if !this.m_done {
      let npc = this.m_busyNPC;
      if !IsDefined(npc) || !npc.IsAttached() {
        // The model is gone, but its garment may still be on the way
        FTLog(s"[FashionHouse] Dress item=\(this.m_busyItem): the model went away while it was loading");
        this.Finish(2.0);
      } else {
        let ts = GameInstance.GetTransactionSystem(npc.GetGame());
        let itemID = ItemID.FromTDBID(TDBID.Create(this.m_busyItem));
        let loading = ts.IsSlotSpawningItem(npc, this.m_busySlot, itemID);
        if this.Wears(npc, this.m_busySlot, this.m_busyItem) && !loading {
          this.Finish(0.30);
        } else if !loading && this.m_age > 1.0 {
          FTLog(s"[FashionHouse] Dress item=\(this.m_busyItem) did not arrive");
          ArrayPush(this.m_tries, this.Key(npc, this.m_busyItem));
          this.Finish(this.m_cancelled ? 2.0 : 0.30);
        } else if this.m_age > 10.0 && !this.m_cancelled {
          FTLog(s"[FashionHouse] Dress item=\(this.m_busyItem) still loading after 10 s: taken off again");
          this.m_cancelled = true;
          ts.RemoveItemFromSlot(npc, this.m_busySlot);
        } else if this.m_age > 20.0 && !this.m_stuck {
          // The gate stays closed: better no more modded clothes than two loading at once
          FTLog(s"[FashionHouse] Dress item=\(this.m_busyItem) never stopped loading: no more modded clothes this session");
          this.m_stuck = true;
          FHGuard.Get().Keep();
        };
      };
    } else {
      this.m_settle -= 0.10;
      if this.m_settle <= 0.0 {
        this.m_busy = false;
        this.m_busyNPC = null;
        FHGuard.Get().End();
        this.DeleteRetired();
        return;
      };
    };
    if this.m_stuck {
      this.DeleteRetired();
      return;
    };
    this.Schedule();
  }

  // Deletes a model, but not while something is loading on it
  public func Retire(id: EntityID) -> Void {
    if this.m_busy && !this.m_stuck && Equals(this.m_busyID, id) {
      ArrayPush(this.m_retired, id);
      return;
    };
    this.Delete(id);
  }

  private func DeleteRetired() -> Void {
    let list = this.m_retired;
    ArrayClear(this.m_retired);
    for id in list {
      this.Delete(id);
    };
  }

  private func Delete(id: EntityID) -> Void {
    let dyn = GameInstance.GetDynamicEntitySystem();
    if IsDefined(dyn) && dyn.IsReady() && EntityID.IsDefined(id) {
      dyn.DeleteEntity(id);
    };
  }

  private func PutOn(npc: ref<NPCPuppet>, slotID: TweakDBID, itemStr: String) -> Void {
    let ts = GameInstance.GetTransactionSystem(npc.GetGame());
    let itemID = ItemID.FromTDBID(TDBID.Create(itemStr));
    ArrayRemove(this.m_fitted, this.Key(npc, itemStr));
    if ts.IsSlotSpawningItem(npc, slotID, itemID) {
      return; // on its way already: removing it may cancel it
    };
    ts.RemoveItemFromSlot(npc, slotID);
    let gave = ts.GiveItem(npc, itemID, 1);
    let can = ts.CanPlaceItemInSlot(npc, slotID, itemID);
    let ok = ts.AddItemToSlot(npc, slotID, itemID);
    FTLog(s"[FashionHouse] Dress item=\(itemStr) slot=\(TDBID.ToStringDEBUG(slotID)) gave=\(gave) can=\(can) add=\(ok)");
  }

  // ---- Step 1: the invisible third-person item, alone and settled, before any clothes ----

  // Clothes come in a first-person version (neck, hood or whole hat cut away) and a third-person one. The game looks in the
  // TppHead slot to choose, and a mannequin has nothing there. Call every 0.1 s until it returns true
  public func WearThirdPerson(npc: ref<NPCPuppet>) -> Bool {
    let item = FHDresser.ThirdPersonItem();
    let slot = t"AttachmentSlots.TppHead";
    let me = this.Key(npc, "");
    if ArrayContains(this.m_ready, me) {
      return true;
    };
    if this.IsMine(npc) && !this.m_stuck {
      return false;
    };
    if this.Wears(npc, slot, item) {
      FTLog("[FashionHouse] Third person item: arrived");
      ArrayPush(this.m_ready, me);
      return true;
    };
    if this.m_stuck || FHGuard.Get().IsSkipped(item) || this.Count(this.m_tries, me + item) >= 2 {
      // It must not turn up later, halfway through dressing
      GameInstance.GetTransactionSystem(npc.GetGame()).RemoveItemFromSlot(npc, slot);
      FTLog("[FashionHouse] Third person item: going on without it");
      ArrayPush(this.m_ready, me);
      return true;
    };
    if this.m_busy {
      return false;
    };
    this.Close(npc, slot, item, 0.0);
    this.PutOn(npc, slot, item);
    return false;
  }

  // ---- Step 2: the clothes ----

  // Before each round of dressing
  public func Begin(npc: ref<NPCPuppet>) -> Void {
    let me = this.Key(npc, "");
    this.m_tries = this.Without(this.m_tries, me);
    if !ArrayContains(this.m_fresh, me) {
      ArrayPush(this.m_fresh, me);
    };
  }

  // Will this garment come at all? Not if it was left out after a crash or did not arrive twice
  public func IsExpected(npc: ref<NPCPuppet>, itemStr: String) -> Bool {
    let rec = TweakDBInterface.GetClothingRecord(TDBID.Create(itemStr));
    if !IsDefined(rec) || FHGuard.Get().IsSkipped(itemStr) {
      return false;
    };
    return !FHDresser.IsModded(rec) || (!this.m_stuck && this.Count(this.m_tries, this.Key(npc, itemStr)) < 2);
  }

  // Call every 0.1 s. Returns true once everything is on (or will not come)
  public func Step(npc: ref<NPCPuppet>, slots: array<TweakDBID>, items: array<String>) -> Bool {
    // Nothing else happens to a model while something modded is loading on it
    if this.IsMine(npc) && !this.m_stuck {
      return false;
    };
    let ts = GameInstance.GetTransactionSystem(npc.GetGame());
    let me = this.Key(npc, "");
    let wanted: array<TweakDBID>;
    let i = 0;
    while i < ArraySize(items) {
      if this.IsExpected(npc, items[i]) {
        ArrayPush(wanted, slots[i]);
      } else {
        FHGuard.Get().Tell(this.GetGameInstance(), items[i]);
      };
      i += 1;
    };

    // What the model should not wear comes off first
    let fresh = ArrayContains(this.m_fresh, me);
    let removed = false;
    for s in FHSlotHelper.GetAllOutfitSlotIDs() {
      if !ArrayContains(wanted, s) {
        let worn = IsDefined(ts.GetItemInSlot(npc, s));
        if fresh || worn {
          ts.RemoveItemFromSlot(npc, s);
        };
        if worn {
          removed = true;
        };
      };
    };
    if fresh {
      ArrayRemove(this.m_fresh, me);
    };
    if removed {
      return false;
    };

    let waiting = false;
    let next = -1;
    i = 0;
    while i < ArraySize(items) {
      if this.IsExpected(npc, items[i]) && !this.Wears(npc, slots[i], items[i]) {
        if FHDresser.IsModded(TweakDBInterface.GetClothingRecord(TDBID.Create(items[i]))) {
          if next < 0 {
            next = i;
          };
        } else {
          let key = this.Key(npc, items[i]);
          if ts.IsSlotSpawningItem(npc, slots[i], ItemID.FromTDBID(TDBID.Create(items[i]))) {
            waiting = true;
          } else if !ArrayContains(this.m_tries, key) {
            this.PutOn(npc, slots[i], items[i]);
            ArrayPush(this.m_tries, key); // asked for once only
            waiting = true;
          };
        };
      };
      i += 1;
    };
    if waiting {
      return false;
    };
    if next < 0 {
      return true;
    };
    if this.m_busy {
      return false; // another model is having something modded put on
    };
    this.Close(npc, slots[next], items[next], 0.0);
    this.PutOn(npc, slots[next], items[next]);
    return false;
  }

  // ---- Step 3: modded headgear that exists only in a third-person version ----

  public func Fit(npc: ref<NPCPuppet>, slots: array<TweakDBID>, items: array<String>) -> Bool {
    if this.m_stuck {
      return true;
    };
    if this.IsMine(npc) {
      return false;
    };
    let fitter = FHHeadFitter.GetInstance(this.GetGameInstance());
    let i = 0;
    while i < ArraySize(items) {
      let key = this.Key(npc, items[i]);
      if (fitter.CanFit(npc, items[i]) || FHDresser.IsOldStyleHat(items[i])) && this.Wears(npc, slots[i], items[i]) && !ArrayContains(this.m_fitted, key) {
        if this.m_busy {
          return false;
        };
        ArrayPush(this.m_fitted, key);
        // The game does not tell when a switch is finished, so allow it a fixed time
        this.Close(npc, slots[i], items[i], 1.0);
        if fitter.CanFit(npc, items[i]) {
          fitter.Apply(npc, items[i]);
        } else {
          FHSlotHelper.ShowHeadgear(npc, items[i], true);
        };
        return false;
      };
      i += 1;
    };
    return true;
  }
}

// How far a model is raised (+) or lowered (-) for its shoes. The game's own shoes, heels too, are made to stand on the floor
// line. Modded heels often reach below it; mods that lift V for them do not lift our models. The player sets the height
// once per kind of shoe in the designer (POSE page); it then counts for every model wearing it. Colours share the height
// where the shoe's names show that they belong together (the game's own shoes and ArchiveXL's shoe!colour)
public class FHShoeService extends ScriptableService {
  private let m_loaded: Bool;
  private let m_keys: array<String>;
  private let m_mm: array<Int32>;

  private func Load() -> Void {
    if this.m_loaded {
      return;
    };
    this.m_loaded = true;
    let storage = FHStorage.Get();
    if !IsDefined(storage) || NotEquals(storage.Exists("shoe_heights.txt"), FileSystemStatus.True) {
      return;
    };
    let file = storage.GetFile("shoe_heights.txt");
    if !IsDefined(file) {
      return;
    };
    for line in file.ReadAsLines() {
      if StrContains(line, "=") {
        ArrayPush(this.m_keys, StrBeforeFirst(line, "="));
        ArrayPush(this.m_mm, StringToInt(StrReplace(StrAfterFirst(line, "="), "\r", ""), 0));
      };
    };
  }

  public static func Key(itemStr: String) -> String {
    let rec = TweakDBInterface.GetClothingRecord(TDBID.Create(itemStr));
    if !IsDefined(rec) {
      return "";
    };
    let app = NameToString(rec.AppearanceName());
    if StrContains(app, "!") {
      return StrBeforeFirst(app, "!"); // ArchiveXL: shoe!colour
    };
    if !FHDresser.IsModded(rec) {
      let parts = StrSplit(app, "_"); // the game's own: s1_casual_01_old_01_
      if ArraySize(parts) >= 3 {
        return parts[0] + "_" + parts[1] + "_" + parts[2];
      };
    };
    return itemStr;
  }

  public func Get(itemStr: String) -> Int32 {
    this.Load();
    let at = ArrayFindFirst(this.m_keys, FHShoeService.Key(itemStr));
    return at >= 0 ? this.m_mm[at] : 0;
  }

  public func Set(itemStr: String, mm: Int32) -> Void {
    this.Load();
    let key = FHShoeService.Key(itemStr);
    if Equals(key, "") {
      return;
    };
    let value = Clamp(mm, -60, 200);
    let at = ArrayFindFirst(this.m_keys, key);
    if at >= 0 {
      this.m_mm[at] = value;
    } else {
      ArrayPush(this.m_keys, key);
      ArrayPush(this.m_mm, value);
    };
    let lines: array<String>;
    let i = 0;
    while i < ArraySize(this.m_keys) {
      if this.m_mm[i] != 0 {
        ArrayPush(lines, s"\(this.m_keys[i])=\(this.m_mm[i])");
      };
      i += 1;
    };
    let storage = FHStorage.Get();
    if IsDefined(storage) {
      let file = storage.GetFile("shoe_heights.txt");
      if IsDefined(file) {
        file.WriteLines(lines, FileSystemWriteMode.Truncate);
      };
    };
    FTLog(s"[FashionHouse] Shoe height \(key): \(value) mm");
  }
}

public abstract class FHShoes {
  public static func Service() -> ref<FHShoeService> {
    return GameInstance.GetScriptableServiceContainer().GetService(n"EquipmentEx.FHShoeService") as FHShoeService;
  }

  // The shoes among these clothes, "" = none
  public static func Find(slots: array<TweakDBID>, items: array<String>) -> String {
    let i = 0;
    while i < ArraySize(items) {
      if Equals(slots[i], t"OutfitSlots.Feet") {
        return items[i];
      };
      i += 1;
    };
    return "";
  }

  // Moves only the drawn body, so it works on a frozen model
  public static func Apply(npc: ref<NPCPuppet>, slots: array<TweakDBID>, items: array<String>) -> Void {
    let root = npc.FindComponentByName(n"root") as IPlacedComponent;
    if !IsDefined(root) {
      return;
    };
    let shoes = FHShoes.Find(slots, items);
    let mm = Equals(shoes, "") ? 0 : FHShoes.Service().Get(shoes);
    root.SetLocalPosition(Vector4(0.0, 0.0, Cast<Float>(mm) * 0.001, 1.0));
  }

  // Log only: heel bones above the floor, to compare with the pose files
  public static func LogFeet(npc: ref<NPCPuppet>, floorZ: Float, label: String, slots: array<TweakDBID>, items: array<String>) -> Void {
    let left: WorldTransform;
    let right: WorldTransform;
    let slotPart = npc.GetSlotComponent();
    if IsDefined(slotPart) && slotPart.GetSlotTransform(n"LeftFoot", left) && slotPart.GetSlotTransform(n"RightFoot", right) {
      let shoes = FHShoes.Find(slots, items);
      let mm = Equals(shoes, "") ? 0 : FHShoes.Service().Get(shoes);
      FTLog(s"[FashionHouse] Feet \(label): left=\(WorldPosition.GetZ(WorldTransform.GetWorldPosition(left)) - floorZ) right=\(WorldPosition.GetZ(WorldTransform.GetWorldPosition(right)) - floorZ) shoes=\(shoes) set=\(mm) mm");
    } else {
      FTLog(s"[FashionHouse] Feet \(label): not found");
    };
  }
}

// Shows modded (ArchiveXL dynamic) items that exist only in a third-person version, e.g. scorpion_opscore_headset&camera=tpp.
// Mannequins do not count as "third person", so ArchiveXL finds no version for them and the item stays invisible.
// ArchiveXL has a way to force it (ConvertAppearanceNameToTPP, "...!variant+camera=tpp"), but in 1.29 its check is broken:
// Dynamic.cpp calls FNV1a64(text, length), which really means FNV1a64(text, seed), so the condition never matches.
// So this adds a copy of the third-person version to the item's loaded .app file, named after exactly that request
// ("...!variant+camera=tpp") and without conditions. ArchiveXL then finds it as a named variant. Nobody else asks for that
// name, so V and other people are not affected. Nothing is written to disk.
public class FHHeadFitter extends ScriptableSystem {
  private let m_tokens: array<ref<ResourceToken>>; // keeps the changed files loaded
  private let m_ready: array<String>;
  private let m_failed: array<String>;

  public static func GetInstance(gi: GameInstance) -> ref<FHHeadFitter> {
    return GameInstance.GetScriptableSystemsContainer(gi).Get(n"EquipmentEx.FHHeadFitter") as FHHeadFitter;
  }

  private func Load(path: ResRef) -> ref<ResourceToken> {
    for t in this.m_tokens {
      if Equals(t.GetPath(), path) {
        return t;
      };
    };
    let token = GameInstance.GetResourceDepot().LoadResource(path);
    if IsDefined(token) {
      ArrayPush(this.m_tokens, token);
    };
    return token;
  }

  private func Key(npc: ref<NPCPuppet>, itemStr: String) -> String {
    return itemStr + "/" + NameToString(npc.GetResolvedGenderName());
  }

  private func Fail(key: String, why: String) -> Bool {
    ArrayPush(this.m_failed, key);
    FTLog(s"[FashionHouse] Third-person version of \(key): \(why)");
    return false;
  }

  // Returns true while files are still loading: ask again a little later
  public func IsWaiting(npc: ref<NPCPuppet>, slotID: TweakDBID, itemStr: String) -> Bool {
    let rec = TweakDBInterface.GetClothingRecord(TDBID.Create(itemStr));
    if !IsDefined(rec) || !StrContains(NameToString(rec.AppearanceName()), "!") {
      return false;
    };
    let key = this.Key(npc, itemStr);
    if ArrayContains(this.m_ready, key) || ArrayContains(this.m_failed, key) {
      return false;
    };
    let itemObj = GameInstance.GetTransactionSystem(npc.GetGame()).GetItemInSlot(npc, slotID);
    if !IsDefined(itemObj) {
      return false;
    };

    // The item's .ent file says which .app file holds its versions
    let entToken = this.Load(itemObj.GetTemplatePath());
    if !IsDefined(entToken) || entToken.IsFailed() {
      return this.Fail(key, "its .ent file did not load");
    };
    if !entToken.IsLoaded() {
      return true;
    };
    let template = entToken.GetResource() as entEntityTemplate;
    if !IsDefined(template) {
      return this.Fail(key, "no entity template");
    };
    let full = NameToString(rec.AppearanceName());
    let base = StrBeforeFirst(full, "!");
    let variant = StrAfterFirst(full, "!");
    let appName = "";
    let appPath: ResourceAsyncRef;
    for ta in template.appearances {
      if Equals(appName, "") && Equals(NameToString(ta.name), base) {
        appName = NotEquals(ta.appearanceName, n"None") ? NameToString(ta.appearanceName) : base;
        appPath = ta.appearanceResource;
      };
    };
    if Equals(appName, "") {
      return this.Fail(key, s"no appearance \(base) among \(ArraySize(template.appearances))");
    };
    let appToken = this.Load(ResourceAsyncRef.GetPath(appPath));
    if !IsDefined(appToken) || appToken.IsFailed() {
      return this.Fail(key, "its .app file did not load");
    };
    if !appToken.IsLoaded() {
      return true;
    };
    let app = appToken.GetResource() as appearanceAppearanceResource;
    if !IsDefined(app) {
      return this.Fail(key, "no appearance file");
    };

    // Best third-person version whose conditions fit a mannequin
    let wanted = appName + "!" + variant + "+camera=tpp";
    let gender = Equals(npc.GetResolvedGenderName(), n"Male") ? "gender=m" : "gender=w";
    let best: ref<appearanceAppearanceDefinition>;
    let bestScore = 0;
    let exists = false;
    for def in app.appearances {
      let name = NameToString(def.name);
      if Equals(name, wanted) {
        exists = true;
      };
      let score = FHHeadFitter.Score(name, appName, variant, gender);
      if score > bestScore {
        bestScore = score;
        best = def;
      };
    };
    if !IsDefined(best) {
      return this.Fail(key, "not needed, it has no third-person version of its own");
    };
    if !exists {
      let copy = new appearanceAppearanceDefinition();
      copy.name = StringToName(wanted);
      copy.parentAppearance = best.parentAppearance;
      copy.partsMasks = best.partsMasks;
      copy.partsValues = best.partsValues;
      copy.partsOverrides = best.partsOverrides;
      copy.proxyMesh = best.proxyMesh;
      copy.proxyMeshAppearance = best.proxyMeshAppearance;
      copy.forcedLodDistance = best.forcedLodDistance;
      copy.visualTags = best.visualTags;
      copy.inheritedVisualTags = best.inheritedVisualTags;
      copy.resolvedDependencies = best.resolvedDependencies;
      copy.looseDependencies = best.looseDependencies;
      copy.censorFlags = best.censorFlags;
      let all = app.appearances;
      ArrayPush(all, copy);
      app.appearances = all;
    };
    ArrayPush(this.m_ready, key);
    FTLog(s"[FashionHouse] Third-person version of \(key): \(wanted) from \(NameToString(best.name)), parts=\(ArraySize(best.partsValues)), new=\(!exists)");
    return false;
  }

  // 0 = does not fit. Only versions made for third person count
  private static func Score(name: String, appName: String, variant: String, gender: String) -> Int32 {
    if !StrContains(name, "&") || StrContains(name, "%") {
      return 0;
    };
    let main = StrBeforeFirst(name, "&");
    let score = 1;
    if StrContains(main, "!") {
      let variants = StrSplit(StrAfterFirst(main, "!"), "!", false);
      if NotEquals(StrBeforeFirst(main, "!"), appName) || !ArrayContains(variants, variant) {
        return 0;
      };
      score += 100;
    } else {
      if NotEquals(main, appName) {
        return 0;
      };
    };
    let thirdPerson = false;
    let conditions = StrSplit(StrAfterFirst(name, "&"), "&", false);
    for c in conditions {
      if Equals(c, "camera=tpp") {
        thirdPerson = true;
      } else if NotEquals(c, gender) && NotEquals(c, "body=base_body") && NotEquals(c, "feet=flat") && NotEquals(c, "sleeves=full") && NotEquals(c, "hair_type=bald") {
        return 0;
      };
      score += 1;
    };
    return thirdPerson ? score : 0;
  }

  public func CanFit(npc: ref<NPCPuppet>, itemStr: String) -> Bool {
    return ArrayContains(this.m_ready, this.Key(npc, itemStr));
  }

  // Only FHDresser.Fit calls this
  public func Apply(npc: ref<NPCPuppet>, itemStr: String) -> Bool {
    if !ArrayContains(this.m_ready, this.Key(npc, itemStr)) {
      return false;
    };
    let tid = TDBID.Create(itemStr);
    let wanted = NameToString(TweakDBInterface.GetClothingRecord(tid).AppearanceName()) + "+camera=tpp";
    GameInstance.GetTransactionSystem(npc.GetGame()).ChangeItemAppearanceByName(npc, ItemID.FromTDBID(tid), StringToName(wanted));
    return true;
  }
}
