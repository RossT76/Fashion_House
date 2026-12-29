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

  // The record a mannequin really wears. Usually the item itself. For modded (ArchiveXL dynamic) head and ear items, e.g.
  // scorpion_opscore_headset!void, it is a copy of the record whose appearance name asks for the third-person version
  // from the start: switching it afterwards (0.9.23 to 0.9.27) was accepted but nothing showed.
  // Extra parts after "+" can override a condition. ArchiveXL 1.29 measures an override's text wrongly (it uses the length
  // of the value only), so the first camera part is padded by six letters to come out as exactly "camera=tpp"; the second
  // is the plain form. "variant=" keeps {variant} working, because the extra parts would otherwise become part of it.
  public static func GetWornID(itemStr: String) -> TweakDBID {
    let tid = TDBID.Create(itemStr);
    let rec = TweakDBInterface.GetClothingRecord(tid);
    if !IsDefined(rec) || !rec.UseHeadgearGarmentAggregator() {
      return tid;
    };
    let base = NameToString(rec.AppearanceName());
    if !StrContains(base, "!") || StrContains(base, "camera=") {
      return tid;
    };
    let copyStr = "FashionHouse.Worn_" + StrReplaceAll(itemStr, ".", "_");
    let copyID = TDBID.Create(copyStr);
    if IsDefined(TweakDBInterface.GetClothingRecord(copyID)) {
      return copyID;
    };
    let variant = StrAfterFirst(base, "!");
    let wanted = base;
    if StrLen(variant) > 0 && !StrContains(variant, "+") {
      wanted += "+variant=" + variant;
    };
    wanted += "+camera=tppxxxxxx+camera=tpp";
    let made = TweakDBManager.CloneRecord(StringToName(copyStr), tid)
      && TweakDBManager.SetFlat(copyID + t".appearanceName", ToVariant(StringToName(wanted)))
      && TweakDBManager.UpdateRecord(copyID);
    FTLog(s"[FashionHouse] Worn copy of \(itemStr): made=\(made) appearance=\(wanted)");
    return made && IsDefined(TweakDBInterface.GetClothingRecord(copyID)) ? copyID : tid;
  }

  // Log only: the drawn parts of a modded head item, to see whether they exist and are switched on
  private static func LogParts(npc: ref<NPCPuppet>, itemStr: String) -> Void {
    let list = "";
    let count = 0;
    for c in npc.GetComponents() {
      if IsDefined(c) && (c.IsA(n"entSkinnedMeshComponent") || c.IsA(n"entGarmentSkinnedMeshComponent")) {
        list += " " + NameToString(c.GetName()) + (c.IsEnabled() ? "" : "(off)");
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
    let tid = FHSlotHelper.GetWornID(itemStr);
    let rec = TweakDBInterface.GetClothingRecord(tid);
    if !IsDefined(rec) || !rec.UseHeadgearGarmentAggregator() {
      return false;
    };
    if StrContains(NameToString(rec.AppearanceName()), "camera=") {
      FHSlotHelper.LogParts(npc, itemStr); // worn as a third-person copy already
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
