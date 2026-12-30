// Fashion House — Idempotent EquipmentEx NPC Slot Registration & Two-Tier Category Helpers
// Uses module EquipmentEx so ExtraSlotConfig is directly accessible (same pattern as EquipmentEx_NPCs.reds).

module EquipmentEx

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

  // Clothes come in a first-person version (neck, hood or whole hat cut away) and a third-person one. The game looks in
  // the TppHead slot to choose, and a mannequin has nothing there. So it wears an invisible item in that slot.
  // Call before any clothes go on. Returns true once the item is there
  public static func WearThirdPerson(npc: ref<NPCPuppet>) -> Bool {
    let ts = GameInstance.GetTransactionSystem(npc.GetGame());
    let slot = t"AttachmentSlots.TppHead";
    if IsDefined(ts.GetItemInSlot(npc, slot)) {
      return true;
    };
    let itemID = ItemID.FromTDBID(t"Items.FashionHouse_ThirdPerson");
    if !ts.IsSlotSpawningItem(npc, slot, itemID) {
      let gave = ts.GiveItem(npc, itemID, 1);
      let can = ts.CanPlaceItemInSlot(npc, slot, itemID);
      let ok = ts.AddItemToSlot(npc, slot, itemID);
      FTLog(s"[FashionHouse] Third person item: gave=\(gave) can=\(can) add=\(ok)");
    };
    return false;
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
      return FHHeadFitter.GetInstance(npc.GetGame()).Apply(npc, itemStr); // ArchiveXL dynamic item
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

// Puts clothes on the mannequins. The game's own clothes go on together, modded (ArchiveXL dynamic) ones strictly one at a
// time, over all mannequins. Crash of 30 Dec 13:35: ten items at once, and ArchiveXL passed on a model name it had not filled
// in yet ("...turtleneck_{gender}_{body}.mesh failed to load ... will crash the game when used")
public class FHDresser extends ScriptableSystem {
  private let m_busyNPC: wref<NPCPuppet>;
  private let m_busySlot: TweakDBID;
  private let m_busySince: Float;
  private let m_busyItem: String;
  private let m_quietSince: Float; // when the item was seen to have arrived; 0 = not yet
  private let m_gaveUp: array<String>;

  public static func GetInstance(gi: GameInstance) -> ref<FHDresser> {
    return GameInstance.GetScriptableSystemsContainer(gi).Get(n"EquipmentEx.FHDresser") as FHDresser;
  }

  private func Now() -> Float {
    return EngineTime.ToFloat(GameInstance.GetEngineTime(this.GetGameInstance()));
  }

  private func Wears(npc: ref<NPCPuppet>, slotID: TweakDBID, tid: TweakDBID) -> Bool {
    let obj = GameInstance.GetTransactionSystem(npc.GetGame()).GetItemInSlot(npc, slotID);
    return IsDefined(obj) && Equals(ItemID.GetTDBID(obj.GetItemID()), tid);
  }

  private func Key(npc: ref<NPCPuppet>, itemStr: String) -> String {
    return s"\(EntityID.GetHash(npc.GetEntityID()))/" + itemStr;
  }

  private func PutOn(npc: ref<NPCPuppet>, slotID: TweakDBID, itemID: ItemID, itemStr: String) -> Void {
    let ts = GameInstance.GetTransactionSystem(npc.GetGame());
    ts.RemoveItemFromSlot(npc, slotID);
    let gave = ts.GiveItem(npc, itemID, 1);
    let can = ts.CanPlaceItemInSlot(npc, slotID, itemID);
    let ok = ts.AddItemToSlot(npc, slotID, itemID);
    FTLog(s"[FashionHouse] Dress item=\(itemStr) slot=\(TDBID.ToStringDEBUG(slotID)) gave=\(gave) can=\(can) add=\(ok)");
  }

  // Call every 0.1 s. Returns true once everything is on (or will not come)
  public func Step(npc: ref<NPCPuppet>, slots: array<TweakDBID>, items: array<String>) -> Bool {
    let ts = GameInstance.GetTransactionSystem(npc.GetGame());
    let now = this.Now();
    let waiting = false;
    let next = -1;
    let i = 0;
    while i < ArraySize(items) {
      let tid = TDBID.Create(items[i]);
      let rec = TweakDBInterface.GetClothingRecord(tid);
      if IsDefined(rec) && !this.Wears(npc, slots[i], tid) {
        let asked = ArrayContains(this.m_gaveUp, this.Key(npc, items[i]));
        if StrContains(NameToString(rec.AppearanceName()), "!") {
          if next < 0 && !asked {
            next = i;
          };
        } else {
          // Leave a garment that is still loading alone: removing it may cancel it
          if ts.IsSlotSpawningItem(npc, slots[i], ItemID.FromTDBID(tid)) {
            waiting = true;
          } else {
            if !asked {
              this.PutOn(npc, slots[i], ItemID.FromTDBID(tid), items[i]);
              ArrayPush(this.m_gaveUp, this.Key(npc, items[i])); // asked for once only
              waiting = true;
            };
          };
        };
      };
      i += 1;
    };

    // Is a modded garment on its way, on this mannequin or another?
    if IsDefined(this.m_busyNPC) {
      if this.m_quietSince == 0.0 && this.Wears(this.m_busyNPC, this.m_busySlot, TDBID.Create(this.m_busyItem)) {
        this.m_quietSince = now;
      };
      if this.m_quietSince > 0.0 {
        if now - this.m_quietSince < 0.20 {
          return false;
        };
      } else if now - this.m_busySince < 1.0 || (now - this.m_busySince < 5.0
        && GameInstance.GetTransactionSystem(this.m_busyNPC.GetGame()).IsSlotSpawningItem(this.m_busyNPC, this.m_busySlot, ItemID.FromTDBID(TDBID.Create(this.m_busyItem)))) {
        return false;
      } else {
        FTLog(s"[FashionHouse] Dress item=\(this.m_busyItem) did not arrive");
        ArrayPush(this.m_gaveUp, this.Key(this.m_busyNPC, this.m_busyItem));
      };
      this.m_busyNPC = null;
      return false;
    };
    if waiting {
      return false;
    };
    if next < 0 {
      return true;
    };
    this.m_busyNPC = npc;
    this.m_busySlot = slots[next];
    this.m_busyItem = items[next];
    this.m_busySince = now;
    this.m_quietSince = 0.0;
    if !ts.IsSlotSpawningItem(npc, slots[next], ItemID.FromTDBID(TDBID.Create(items[next]))) {
      this.PutOn(npc, slots[next], ItemID.FromTDBID(TDBID.Create(items[next])), items[next]);
    };
    return false;
  }

  // Before dressing starts: earlier failures no longer count
  public func Begin(npc: ref<NPCPuppet>) -> Void {
    let prefix = this.Key(npc, "");
    let kept: array<String>;
    for k in this.m_gaveUp {
      if !StrBeginsWith(k, prefix) {
        ArrayPush(kept, k);
      };
    };
    this.m_gaveUp = kept;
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
