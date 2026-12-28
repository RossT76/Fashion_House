// Fashion House — Phase 0 Spike A: Minimal NPC Outfit Persistence Test
// Target: Pearl (BeAPimp worker: Character.ServiceDancerFemale / service__tubedancer_wa_tube_dancer_09_ground_censored)
// Goal: Verify EquipmentEx-slotted modded clothes equip cleanly on spawn and return after leaving the area / reloading a save.
// Remove this folder (r6\scripts\FashionHouse_SpikeA) once Spike A is complete.

module FashionHouse.SpikeA

@addField(NPCPuppet)
private let m_fhSpikeApplied: Bool;

public class FHSpikeCallback extends DelayCallback {
  public let m_npc: wref<NPCPuppet>;
  public let m_stage: Int32;

  public static func Create(npc: wref<NPCPuppet>, stage: Int32) -> ref<FHSpikeCallback> {
    let cb = new FHSpikeCallback();
    cb.m_npc = npc;
    cb.m_stage = stage;
    return cb;
  }

  public func Call() -> Void {
    if !IsDefined(this.m_npc) || !this.m_npc.IsAttached() {
      return;
    };

    let npc = this.m_npc;
    let gi = npc.GetGame();
    let ts = GameInstance.GetTransactionSystem(gi);
    let ds = GameInstance.GetDelaySystem(gi);

    let dressSlot = t"OutfitSlots.TorsoInner";
    let shoesSlot = t"OutfitSlots.Feet";
    let glassesSlot = t"OutfitSlots.Glasses";

    let dressItem = ItemID.FromTDBID(t"Items.angel_dress_white");
    let shoesItem = ItemID.FromTDBID(t"Items.adidas_superstar_shoes_red");
    let glassesItem = ItemID.FromTDBID(t"Items.Glasses_01_basic_01");

    if this.m_stage == 1 {
      let appName = npc.GetCurrentAppearanceName();
      if NotEquals(appName, n"service__tubedancer_wa_tube_dancer_09_ground_censored") {
        return;
      };

      if npc.m_fhSpikeApplied {
        return;
      };
      npc.m_fhSpikeApplied = true;

      FTLog(s"[FashionHouse SpikeA] Matched Pearl (app=\(NameToString(appName))). Stage 1: clearing slots...");

      ts.RemoveItemFromSlot(npc, dressSlot);
      ts.RemoveItemFromSlot(npc, shoesSlot);
      ts.RemoveItemFromSlot(npc, glassesSlot);

      ds.DelayCallback(FHSpikeCallback.Create(npc, 2), 0.30);
      return;
    };

    if this.m_stage == 2 {
      FTLog("[FashionHouse SpikeA] Stage 2: equipping Angel Dress (white), Adidas Superstar (red), and Glasses...");

      this.EquipSlot(ts, npc, dressSlot, dressItem);
      this.EquipSlot(ts, npc, shoesSlot, shoesItem);
      this.EquipSlot(ts, npc, glassesSlot, glassesItem);

      ds.DelayCallback(FHSpikeCallback.Create(npc, 3), 0.35);
      return;
    };

    if this.m_stage == 3 {
      let okDress = IsDefined(ts.GetItemInSlot(npc, dressSlot));
      let okShoes = IsDefined(ts.GetItemInSlot(npc, shoesSlot));
      let okGlasses = IsDefined(ts.GetItemInSlot(npc, glassesSlot));

      if !okDress {
        FTLog("[FashionHouse SpikeA] Stage 3 settle: dress missing -> re-equipping");
        this.EquipSlot(ts, npc, dressSlot, dressItem);
      };
      if !okShoes {
        FTLog("[FashionHouse SpikeA] Stage 3 settle: shoes missing -> re-equipping");
        this.EquipSlot(ts, npc, shoesSlot, shoesItem);
      };
      if !okGlasses {
        FTLog("[FashionHouse SpikeA] Stage 3 settle: glasses missing -> re-equipping");
        this.EquipSlot(ts, npc, glassesSlot, glassesItem);
      };

      FTLog(s"[FashionHouse SpikeA] Stage 3 done (app=\(NameToString(npc.GetCurrentAppearanceName())), dress=\(okDress), shoes=\(okShoes), glasses=\(okGlasses))");
    };
  }

  private func EquipSlot(ts: ref<TransactionSystem>, npc: ref<NPCPuppet>, slotID: TweakDBID, itemID: ItemID) -> Void {
    if !ItemID.IsValid(itemID) {
      FTLog("[FashionHouse SpikeA] WARNING: Invalid ItemID for slot");
      return;
    };
    ts.RemoveItemFromSlot(npc, slotID);
    ts.GiveItem(npc, itemID, 1);
    ts.AddItemToSlot(npc, slotID, itemID, true);
  }
}

@wrapMethod(NPCPuppet)
protected cb func OnGameAttached() -> Bool {
  let result = wrappedMethod();
  if Equals(this.GetRecordID(), t"Character.ServiceDancerFemale") {
    this.m_fhSpikeApplied = false;
    GameInstance.GetDelaySystem(this.GetGame()).DelayCallback(FHSpikeCallback.Create(this, 1), 0.40);
  };
  return result;
}

@wrapMethod(NPCPuppet)
protected cb func OnDetach() -> Bool {
  this.m_fhSpikeApplied = false;
  return wrappedMethod();
}
