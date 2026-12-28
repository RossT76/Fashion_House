// Fashion House — Idempotent EquipmentEx NPC Slot Registration & Category Helpers
// Uses module EquipmentEx so ExtraSlotConfig is directly accessible (same pattern as EquipmentEx_NPCs.reds).

module EquipmentEx

public class RegisterFHOutfitSlotsToNPCs extends ScriptableTweak {
  protected func OnApply() -> Void {
    let outfitSlots = OutfitConfig.OutfitSlots();
    if ArraySize(outfitSlots) == 0 {
      return;
    };

    let batch = TweakDBManager.StartBatch();
    for record in TweakDBInterface.GetRecords(n"Character_Record") {
      let character = record as Character_Record;
      if IsDefined(character) {
        let characterSlots = TweakDBInterface.GetForeignKeyArray(character.GetID() + t".attachmentSlots");
        if ArrayContains(characterSlots, t"AttachmentSlots.Chest") {
          let modified = false;
          for outfitSlot in outfitSlots {
            if !ArrayContains(characterSlots, outfitSlot.slotID) {
              ArrayPush(characterSlots, outfitSlot.slotID);
              modified = true;
            };
          };
          if modified {
            batch.SetFlat(character.GetID() + t".attachmentSlots", characterSlots);
            batch.UpdateRecord(character.GetID());
          };
        };
      };
    };
    batch.Commit();
  }
}

public abstract class FHSlotHelper {
  public static func GetCategoryName(cat: Int32) -> String {
    switch cat {
      case 0: return "ALL";
      case 1: return "HEAD";
      case 2: return "NECK";
      case 3: return "UPPER";
      case 4: return "LOWER";
      case 5: return "HANDS";
      case 6: return "FEET";
      case 7: return "FULL";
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

    if StrContains(s, "head") || StrContains(s, "balaclava") || StrContains(s, "mask")
    || StrContains(s, "glasses") || StrContains(s, "eye") || StrContains(s, "wreath")
    || StrContains(s, "ear") {
      return 1;
    };
    if StrContains(s, "neck") {
      return 2;
    };
    if StrContains(s, "torso") || StrContains(s, "chest") || StrContains(s, "back")
    || StrContains(s, "shoulder") {
      return 3;
    };
    if StrContains(s, "leg") || StrContains(s, "waist") || StrContains(s, "thigh")
    || StrContains(s, "knee") || StrContains(s, "underwearbottom") {
      return 4;
    };
    if StrContains(s, "hand") || StrContains(s, "finger") || StrContains(s, "wrist")
    || StrContains(s, "elbow") {
      return 5;
    };
    if StrContains(s, "feet") || StrContains(s, "ankle") || StrContains(s, "toe") {
      return 6;
    };
    return 7;
  }
}
