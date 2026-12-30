// Fashion House — Dynamic Modded Clothing Catalog + Virtual Atelier Brand Grouping

module FashionHouse.Catalog
import EquipmentEx.*
import FashionHouse.Storage.*
import RedFileSystem.*

@if(ModuleExists("VirtualAtelier.Systems"))
import VirtualAtelier.Systems.*

@if(ModuleExists("VirtualAtelier.Core"))
import VirtualAtelier.Core.*

public class FHBrandBox {
  public let brand: String;
  public static func Make(b: String) -> ref<FHBrandBox> {
    let x = new FHBrandBox();
    x.brand = b;
    return x;
  }
}

// One clothing tag: its name as shown ("" = not useful to a player) and how many items have it
public class FHTagBox {
  public let name: String;
  public let count: Int32;
}

public class FHClothingItem {
  public let recordID: TweakDBID;
  public let idStr: String;
  public let displayName: String;
  public let searchKey: String;
  public let defaultSlot: TweakDBID;
  public let category: Int32;
  public let brand: String;
  public let tags: array<String>;
  public let brandAt: Int32;          // place in GetBrands()
  public let tagsAt: array<Int32>;    // places in GetTags()
}

public class FHCatalog {
  private let m_built: Bool;
  private let m_items: array<ref<FHClothingItem>>;
  private let m_brands: array<String>;
  private let m_tags: array<String>;
  private let m_tagKeys: array<CName>; // same order as m_tagBoxes
  private let m_tagBoxes: array<ref<FHTagBox>>;
  private let m_favorites: array<String>;

  public func IsBuilt() -> Bool {
    return this.m_built;
  }

  public func GetTotalCount() -> Int32 {
    return ArraySize(this.m_items);
  }

  // For clothes that no Virtual Atelier shop sells: the game's own, and mods without a shop
  public static func NoBrand() -> String {
    return "No brand";
  }

  // "ALL BRANDS" first, then A to Z, "No brand" last
  public func GetBrands() -> array<String> {
    return this.m_brands;
  }

  // "ALL TAGS" first, then A to Z
  public func GetTags() -> array<String> {
    return this.m_tags;
  }

  public func IsFavorite(idStr: String) -> Bool {
    return ArrayContains(this.m_favorites, idStr);
  }

  public func ToggleFavorite(idStr: String) -> Bool {
    if ArrayContains(this.m_favorites, idStr) {
      ArrayRemove(this.m_favorites, idStr);
      this.SaveFavorites();
      return false;
    };
    ArrayPush(this.m_favorites, idStr);
    this.SaveFavorites();
    return true;
  }

  public func EnsureBuilt(gi: GameInstance) -> Void {
    if this.m_built {
      return;
    };
    this.m_built = true;
    this.LoadFavorites();

    ArrayClear(this.m_items);
    ArrayClear(this.m_brands);
    ArrayPush(this.m_brands, "ALL BRANDS");

    let brandByHash = new inkHashMap();
    ArrayClear(this.m_tagBoxes);
    ArrayClear(this.m_tagKeys);
    this.CollectAtelierBrands(gi, brandByHash);

    let outfitSys = OutfitSystem.GetInstance(gi);
    let records = TweakDBInterface.GetRecords(n"Clothing_Record");
    let count = ArraySize(records);
    let i = 0;

    while i < count {
      let rec = records[i] as Clothing_Record;
      if IsDefined(rec) {
        let rid = rec.GetID();
        let idStr = TDBID.ToStringDEBUG(rid);
        if StrBeginsWith(idStr, "Items.") {
          let item = new FHClothingItem();
          item.recordID = rid;
          item.idStr = idStr;

          let locName = GetLocalizedTextByKey(rec.DisplayName());
          if Equals(locName, "") || StrBeginsWith(locName, "LocKey#") {
            item.displayName = StrAfterFirst(idStr, "Items.");
          } else {
            item.displayName = locName;
          };

          let slotID = t"";
          if IsDefined(outfitSys) {
            slotID = outfitSys.GetItemSlot(rid);
          };
          if !TDBID.IsValid(slotID) {
            let pSlots: array<wref<AttachmentSlot_Record>>;
            rec.PlacementSlots(pSlots);
            if ArraySize(pSlots) > 0 {
              slotID = pSlots[0].GetID();
            } else {
              slotID = t"OutfitSlots.TorsoInner";
            };
          };

          item.defaultSlot = slotID;
          item.category = FHSlotHelper.GetCategoryForSlot(slotID);

          let brand = FHCatalog.NoBrand();
          let box = brandByHash.Get(TDBID.ToNumber(rid)) as FHBrandBox;
          if IsDefined(box) && NotEquals(box.brand, "") {
            brand = box.brand;
          };
          item.brand = brand;
          if !ArrayContains(this.m_brands, brand) {
            ArrayPush(this.m_brands, brand);
          };

          let tagText = "";
          this.AddTags(item, rec.VisualTags());
          this.AddTags(item, rec.Tags());
          for tagName in item.tags {
            tagText += " " + tagName;
          };

          item.searchKey = UTF8StrLower(item.displayName + " " + idStr + " " + brand + tagText);
          ArrayPush(this.m_items, item);
        };
      };
      i += 1;
    };

    this.SortBrands();
    this.BuildTagList();
    for entry in this.m_items {
      entry.brandAt = ArrayFindFirst(this.m_brands, entry.brand);
      for entryTag in entry.tags {
        let at = ArrayFindFirst(this.m_tags, entryTag);
        if at > 0 {
          ArrayPush(entry.tagsAt, at);
        };
      };
    };
    FTLog(s"[FashionHouse] Catalog indexed \(ArraySize(this.m_items)) clothing items across \(ArraySize(this.m_brands) - 1) brands and \(ArraySize(this.m_tags) - 1) tags (\(ArraySize(this.m_tagBoxes)) different ones seen).");
    let sample = "";
    for name in this.m_tags {
      if StrLen(sample) < 400 {
        sample += " " + name;
      };
    };
    FTLog(s"[FashionHouse] Tags:\(sample)");
  }

  // Each different tag is judged and named once, then found again by its CName (a hash map keyed with NameToHash never
  // found anything again: in 0.9.28 every one of 89186 tags counted as new, so none reached the list)
  private func AddTags(item: ref<FHClothingItem>, tags: array<CName>) -> Void {
    for tag in tags {
      let at = ArrayFindFirst(this.m_tagKeys, tag);
      let box: ref<FHTagBox>;
      if at >= 0 {
        box = this.m_tagBoxes[at];
      } else {
        box = new FHTagBox();
        box.name = FHCatalog.CleanTag(NameToString(tag));
        ArrayPush(this.m_tagKeys, tag);
        ArrayPush(this.m_tagBoxes, box);
      };
      if NotEquals(box.name, "") && !ArrayContains(item.tags, box.name) {
        ArrayPush(item.tags, box.name);
        box.count += 1;
      };
    };
  }

  // Returns "" for tags that only mean something to the game or to other mods
  private static func CleanTag(tag: String) -> String {
    let noise = ["Clothing", "Equipment", "Outfit", "Underwear", "FabricEnhancer", "DeprecatedFabricEnhancer", "DeprecatedRecipe",
      "HideInBackpackUI", "HideInUI", "HideAtVendor", "SkipActivityLog", "NoDrop", "Unequip", "UnequipBlocked", "TransmogBlocked",
      "DummyPart", "CraftingPart", "HasModel", "EmptySlots", "Quest", "Iconic", "EP1", "DLCStashItem", "AutoScalingItem", "ScaleToPlayer",
      "RescalePL", "FppHead", "TppHead", "Uncommon", "Common", "Rare", "Epic", "Legendary", "Medium", "SQ027", "MQ001", "None"];
    if StrLen(tag) < 3 || ArrayContains(noise, tag) || StrContains(tag, "_") || StrContains(tag, ".") {
      return "";
    };
    if StrEndsWith(tag, "Mod") || StrEndsWith(tag, "Armor") || StrEndsWith(tag, "Clothing") || StrEndsWith(tag, "Consumable") || StrEndsWith(tag, "Materials")
    || StrBeginsWith(UTF8StrLower(tag), "hide") || StrBeginsWith(UTF8StrLower(tag), "force") {
      return "";
    };
    return tag;
  }

  private func SortBrands() -> Void {
    let sorted: array<String>;
    let hasNone = false;
    for name in this.m_brands {
      if Equals(name, FHCatalog.NoBrand()) {
        hasNone = true;
      } else if NotEquals(name, "ALL BRANDS") {
        ArrayPush(sorted, name);
        let at = ArraySize(sorted) - 1;
        while at > 0 && UnicodeStringLessThan(UTF8StrLower(sorted[at]), UTF8StrLower(sorted[at - 1])) {
          let earlier = sorted[at - 1];
          sorted[at - 1] = sorted[at];
          sorted[at] = earlier;
          at -= 1;
        };
      };
    };
    ArrayClear(this.m_brands);
    ArrayPush(this.m_brands, "ALL BRANDS");
    for name in sorted {
      ArrayPush(this.m_brands, name);
    };
    if hasNone {
      ArrayPush(this.m_brands, FHCatalog.NoBrand());
    };
  }

  // The selector lists tags with at least 3 items. Rarer ones can still be found by typing them
  private func BuildTagList() -> Void {
    let names: array<String>;
    for box in this.m_tagBoxes {
      if box.count >= 3 && !ArrayContains(names, box.name) {
        // Add at the end, then move forward to its place. (ArrayInsert does nothing at the end of an array, so 0.9.27's list stayed empty)
        ArrayPush(names, box.name);
        let at = ArraySize(names) - 1;
        while at > 0 && UnicodeStringLessThan(names[at], names[at - 1]) {
          let earlier = names[at - 1];
          names[at - 1] = names[at];
          names[at] = earlier;
          at -= 1;
        };
      };
    };
    ArrayClear(this.m_tags);
    ArrayPush(this.m_tags, "ALL TAGS");
    for name in names {
      ArrayPush(this.m_tags, name);
    };
  }

  @if(ModuleExists("VirtualAtelier.Systems"))
  private func CollectAtelierBrands(gi: GameInstance, brandByHash: ref<inkHashMap>) -> Void {
    let mgr = VirtualAtelierStoresManager.GetInstance(gi);
    if !IsDefined(mgr) {
      return;
    };
    let stores = mgr.GetStores();
    for store in stores {
      if IsDefined(store) && NotEquals(store.storeName, "") {
        for itemStr in store.items {
          let tid = TDBID.Create(itemStr);
          // Filter out weapons, cyberware, consumables — clothing records only
          if IsDefined(TweakDBInterface.GetClothingRecord(tid)) {
            let key = TDBID.ToNumber(tid);
            if !brandByHash.KeyExist(key) {
              brandByHash.Insert(key, FHBrandBox.Make(store.storeName));
            };
          };
        };
      };
    };
  }

  @if(!ModuleExists("VirtualAtelier.Systems"))
  private func CollectAtelierBrands(gi: GameInstance, brandByHash: ref<inkHashMap>) -> Void {
  }

  public func Filter(category: Int32, brand: String, tagFilter: String, query: String, favoritesOnly: Bool) -> array<ref<FHClothingItem>> {
    let out: array<ref<FHClothingItem>>;
    let q = UTF8StrLower(query);
    let hasQuery = NotEquals(q, "");
    let hasBrand = NotEquals(brand, "") && NotEquals(brand, "ALL BRANDS");
    let hasTag = NotEquals(tagFilter, "") && NotEquals(tagFilter, "ALL TAGS");

    for item in this.m_items {
      let ok = true;
      if favoritesOnly && !ArrayContains(this.m_favorites, item.idStr) {
        ok = false;
      };
      if ok && category > 0 && item.category != category {
        ok = false;
      };
      if ok && hasBrand && NotEquals(item.brand, brand) {
        ok = false;
      };
      if ok && hasTag && !ArrayContains(item.tags, tagFilter) {
        ok = false;
      };
      if ok && hasQuery && !StrContains(item.searchKey, q) {
        ok = false;
      };
      if ok {
        ArrayPush(out, item);
      };
    };
    return out;
  }

  // How many of these items each brand has, in the order of GetBrands(). The first number is all of them
  public func CountBrands(items: array<ref<FHClothingItem>>) -> array<Int32> {
    let counts: array<Int32>;
    ArrayResize(counts, ArraySize(this.m_brands));
    counts[0] = ArraySize(items);
    for item in items {
      if item.brandAt > 0 {
        counts[item.brandAt] += 1;
      };
    };
    return counts;
  }

  // The same for GetTags()
  public func CountTags(items: array<ref<FHClothingItem>>) -> array<Int32> {
    let counts: array<Int32>;
    ArrayResize(counts, ArraySize(this.m_tags));
    counts[0] = ArraySize(items);
    for item in items {
      for at in item.tagsAt {
        counts[at] += 1;
      };
    };
    return counts;
  }

  private func LoadFavorites() -> Void {
    ArrayClear(this.m_favorites);
    let storage = FHStorage.Get();
    if !IsDefined(storage) {
      return;
    };
    if Equals(storage.Exists("favorites.txt"), FileSystemStatus.True) {
      let file = storage.GetFile("favorites.txt");
      if IsDefined(file) {
        let lines = file.ReadAsLines();
        for line in lines {
          if NotEquals(line, "") && !ArrayContains(this.m_favorites, line) {
            ArrayPush(this.m_favorites, line);
          };
        };
      };
    };
  }

  private func SaveFavorites() -> Void {
    let storage = FHStorage.Get();
    if !IsDefined(storage) {
      return;
    };
    let file = storage.GetFile("favorites.txt");
    if IsDefined(file) {
      file.WriteLines(this.m_favorites, FileSystemWriteMode.Truncate);
    };
  }
}
