// Fashion House — Dynamic Modded Clothing Catalog + Virtual Atelier Brand Grouping

module FashionHouse.Catalog
import EquipmentEx.*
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

public class FHClothingItem {
  public let recordID: TweakDBID;
  public let idStr: String;
  public let displayName: String;
  public let searchKey: String;
  public let defaultSlot: TweakDBID;
  public let category: Int32;
  public let brand: String;
}

public class FHCatalog {
  private let m_built: Bool;
  private let m_items: array<ref<FHClothingItem>>;
  private let m_brands: array<String>;
  private let m_favorites: array<String>;

  public func IsBuilt() -> Bool {
    return this.m_built;
  }

  public func GetTotalCount() -> Int32 {
    return ArraySize(this.m_items);
  }

  public func GetBrands() -> array<String> {
    return this.m_brands;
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

          let brand = "Uncategorized / Modded";
          let box = brandByHash.Get(TDBID.ToNumber(rid)) as FHBrandBox;
          if IsDefined(box) && NotEquals(box.brand, "") {
            brand = box.brand;
          };
          item.brand = brand;
          if !ArrayContains(this.m_brands, brand) {
            ArrayPush(this.m_brands, brand);
          };

          item.searchKey = UTF8StrLower(item.displayName + " " + idStr + " " + brand);
          ArrayPush(this.m_items, item);
        };
      };
      i += 1;
    };

    FTLog(s"[FashionHouse] Catalog indexed \(ArraySize(this.m_items)) clothing items across \(ArraySize(this.m_brands) - 1) brands.");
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

  public func Filter(category: Int32, brand: String, query: String, favoritesOnly: Bool) -> array<ref<FHClothingItem>> {
    let out: array<ref<FHClothingItem>>;
    let q = UTF8StrLower(query);
    let hasQuery = NotEquals(q, "");
    let hasBrand = NotEquals(brand, "") && NotEquals(brand, "ALL BRANDS");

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
      if ok && hasQuery && !StrContains(item.searchKey, q) {
        ok = false;
      };
      if ok {
        ArrayPush(out, item);
      };
    };
    return out;
  }

  private func LoadFavorites() -> Void {
    ArrayClear(this.m_favorites);
    let storage = FileSystem.GetStorage("FashionHouse");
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
    let storage = FileSystem.GetStorage("FashionHouse");
    if !IsDefined(storage) {
      return;
    };
    let file = storage.GetFile("favorites.txt");
    if IsDefined(file) {
      file.WriteLines(this.m_favorites, FileSystemWriteMode.Truncate);
    };
  }
}
