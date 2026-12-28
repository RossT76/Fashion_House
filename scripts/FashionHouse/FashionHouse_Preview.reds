// Fashion House — Isolated On-Screen 3D Preview Puppet (garment_item_preview.inkwidget)
// Keeps all 4 live window mannequins 100% untouched while designing outfits on an isolated studio model.

module FashionHouse.Preview
import EquipmentEx.*
import FashionHouse.Mannequins.*

@addField(WardrobeSetPreviewGameController)
public let fhPreviewOwned: Bool;

public class FHPreviewSystem extends ScriptableSystem {
  private let m_active: Bool;
  private let m_targetWindowIdx: Int32;
  private let m_token: ref<inkGameNotificationToken>;
  private let m_previewCtrl: wref<WardrobeSetPreviewGameController>;
  private let m_previewImage: wref<inkImage>;
  private let m_currentYaw: Float;
  private let m_currentZoom: Float;

  // Isolated Draft State (never touches live window mannequins until CommitDraftToWindow)
  private let m_draftIsMale: Bool;
  private let m_draftFinishIndex: Int32;
  private let m_draftPoseIndex: Int32;
  private let m_draftEntries: array<ref<FHSlotEntry>>;

  public static func GetInstance(gi: GameInstance) -> ref<FHPreviewSystem> {
    return GameInstance.GetScriptableSystemsContainer(gi).Get(n"FashionHouse.Preview.FHPreviewSystem") as FHPreviewSystem;
  }

  public func IsActive() -> Bool {
    return this.m_active;
  }

  public func GetTargetWindowIndex() -> Int32 {
    return this.m_targetWindowIdx;
  }

  public func GetDraftIsMale() -> Bool {
    return this.m_draftIsMale;
  }

  public func GetDraftFinishIndex() -> Int32 {
    return this.m_draftFinishIndex;
  }

  public func GetDraftPoseIndex() -> Int32 {
    return this.m_draftPoseIndex;
  }

  public func GetDraftEntries() -> array<ref<FHSlotEntry>> {
    return this.m_draftEntries;
  }

  public func LoadDraftFromWindow(windowIdx: Int32) -> Void {
    let fhSys = FashionHouseSystem.GetInstance(this.GetGameInstance());
    this.m_targetWindowIdx = windowIdx;
    ArrayClear(this.m_draftEntries);
    if IsDefined(fhSys) {
      let m = fhSys.GetMannequin(windowIdx);
      if IsDefined(m) {
        this.m_draftIsMale = m.isMale;
        this.m_draftFinishIndex = m.finishIndex;
        this.m_draftPoseIndex = m.poseIndex;
        for e in m.entries {
          let copy = new FHSlotEntry();
          copy.slotID = e.slotID;
          copy.slotStr = e.slotStr;
          copy.itemStr = e.itemStr;
          ArrayPush(this.m_draftEntries, copy);
        };
      };
    };
    this.SyncDraftToPreviewPuppet();
  }

  public func OpenPreview(gameCtrl: ref<inkGameController>, windowIdx: Int32) -> Void {
    this.ClosePreview();
    this.LoadDraftFromWindow(windowIdx);
    this.m_active = true;
    this.m_currentYaw = 0.0;
    this.m_currentZoom = 1.0;

    if IsDefined(gameCtrl) {
      let data = new InventoryItemPreviewData();
      data.queueName = n"modal_popup";
      data.notificationName = n"base\\gameplay\\gui\\widgets\\notifications\\garment_item_preview.inkwidget";
      data.isBlocking = false;
      data.useCursor = false;
      this.m_token = gameCtrl.ShowGameNotification(data);
    };
  }

  public func ClosePreview() -> Void {
    this.m_active = false;
    this.m_previewCtrl = null;
    this.m_previewImage = null;
    if IsDefined(this.m_token) {
      let tok = this.m_token;
      this.m_token = null;
      tok.TriggerCallback(null);
    };
  }

  public func AttachPreviewController(ctrl: ref<WardrobeSetPreviewGameController>) -> Void {
    this.m_previewCtrl = ctrl;
    let root = ctrl.GetRootCompoundWidget();
    if IsDefined(root) {
      root.SetInteractive(false);
      // Hide the vanilla crimson bg and window frame so our full-screen Designer UI stays crisp and clickable
      let bg = root.GetWidget(n"bg");
      if IsDefined(bg) {
        bg.SetVisible(false);
      };
      let win = root.GetWidget(n"wrapper/window");
      if IsDefined(win) {
        win.SetVisible(false);
      };
      let img = root.GetWidget(n"wrapper/preview") as inkImage;
      if IsDefined(img) {
        img.SetInteractive(false);
        // Shift from screen center (1920) to left stage center (~960) on the 3840x2160 InkUI canvas
        img.SetTranslation(Vector2(-960.0, 0.0));
        img.SetScale(Vector2(1.0, 1.0));
        this.m_previewImage = img;
      };
    };
  }

  public func DetachPreviewController(ctrl: ref<WardrobeSetPreviewGameController>) -> Void {
    this.m_previewCtrl = null;
    this.m_previewImage = null;
  }

  public func OnPreviewPuppetReady() -> Void {
    this.SyncDraftToPreviewPuppet();
  }

  public func SyncDraftToPreviewPuppet() -> Void {
    if !IsDefined(this.m_previewCtrl) {
      return;
    };
    let puppet = this.m_previewCtrl.GetGamePuppet();
    if !IsDefined(puppet) {
      return;
    };
    let ts = GameInstance.GetTransactionSystem(this.GetGameInstance());
    if !IsDefined(ts) {
      return;
    };

    // Strip ONLY clothing items (never touch body/head/arms customization items!)
    let allSlots = FHSlotHelper.GetAllOutfitSlotIDs();
    for s in allSlots {
      let obj = ts.GetItemInSlot(puppet, s);
      if IsDefined(obj) && RPGManager.IsItemClothing(obj.GetItemID()) {
        ts.RemoveItemFromSlot(puppet, s, true);
      };
    };
    let baseSlots: array<TweakDBID>;
    ArrayPush(baseSlots, t"AttachmentSlots.Head");
    ArrayPush(baseSlots, t"AttachmentSlots.Eyes");
    ArrayPush(baseSlots, t"AttachmentSlots.Chest");
    ArrayPush(baseSlots, t"AttachmentSlots.Torso");
    ArrayPush(baseSlots, t"AttachmentSlots.Legs");
    ArrayPush(baseSlots, t"AttachmentSlots.Feet");
    ArrayPush(baseSlots, t"AttachmentSlots.Outfit");
    for bs in baseSlots {
      let bobj = ts.GetItemInSlot(puppet, bs);
      if IsDefined(bobj) && RPGManager.IsItemClothing(bobj.GetItemID()) {
        ts.RemoveItemFromSlot(puppet, bs, true);
      };
    };

    // Equip all draft items onto the isolated on-screen preview puppet
    for e in this.m_draftEntries {
      let tid = TDBID.Create(e.itemStr);
      if IsDefined(TweakDBInterface.GetClothingRecord(tid)) {
        let itemID = ItemID.FromTDBID(tid);
        if ItemID.IsValid(itemID) {
          ts.GiveItem(puppet, itemID, 1);
          ts.AddItemToSlot(puppet, e.slotID, itemID, true);
        };
      };
    };
  }

  public func DraftEquipItem(slotID: TweakDBID, itemStr: String) -> Void {
    let slotStr = TDBID.ToStringDEBUG(slotID);
    let updated = false;
    for e in this.m_draftEntries {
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
      ArrayPush(this.m_draftEntries, ne);
    };

    if IsDefined(this.m_previewCtrl) {
      let puppet = this.m_previewCtrl.GetGamePuppet();
      if IsDefined(puppet) {
        let ts = GameInstance.GetTransactionSystem(this.GetGameInstance());
        let tid = TDBID.Create(itemStr);
        let itemID = ItemID.FromTDBID(tid);
        if ItemID.IsValid(itemID) {
          ts.RemoveItemFromSlot(puppet, slotID, true);
          ts.GiveItem(puppet, itemID, 1);
          ts.AddItemToSlot(puppet, slotID, itemID, true);
        };
      };
    };
  }

  public func DraftUnequipSlot(slotID: TweakDBID) -> Void {
    let next: array<ref<FHSlotEntry>>;
    for e in this.m_draftEntries {
      if NotEquals(e.slotID, slotID) {
        ArrayPush(next, e);
      };
    };
    this.m_draftEntries = next;

    if IsDefined(this.m_previewCtrl) {
      let puppet = this.m_previewCtrl.GetGamePuppet();
      if IsDefined(puppet) {
        GameInstance.GetTransactionSystem(this.GetGameInstance()).RemoveItemFromSlot(puppet, slotID, true);
      };
    };
  }

  public func DraftStripAll() -> Void {
    ArrayClear(this.m_draftEntries);
    this.SyncDraftToPreviewPuppet();
  }

  public func DraftToggleGender() -> Void {
    this.m_draftIsMale = !this.m_draftIsMale;
  }

  public func DraftCycleFinish() -> Void {
    this.m_draftFinishIndex = (this.m_draftFinishIndex + 1) % FashionHouseSystem.GetFinishCount();
  }

  public func DraftCyclePose() -> Void {
    this.m_draftPoseIndex = (this.m_draftPoseIndex + 1) % FashionHouseSystem.GetPoseCount();
  }

  public func DraftLoadLookbook(lbIndex: Int32) -> Void {
    let fhSys = FashionHouseSystem.GetInstance(this.GetGameInstance());
    if !IsDefined(fhSys) {
      return;
    };
    let lbs = fhSys.GetLookbooks();
    if lbIndex < 0 || lbIndex >= ArraySize(lbs) {
      return;
    };
    let lb = lbs[lbIndex];
    ArrayClear(this.m_draftEntries);
    for e in lb.entries {
      let copy = new FHSlotEntry();
      copy.slotID = e.slotID;
      copy.slotStr = e.slotStr;
      copy.itemStr = e.itemStr;
      ArrayPush(this.m_draftEntries, copy);
    };
    this.SyncDraftToPreviewPuppet();
  }

  public func DraftSaveLookbook() -> Void {
    let fhSys = FashionHouseSystem.GetInstance(this.GetGameInstance());
    if IsDefined(fhSys) {
      fhSys.SaveLookbookFromDraft(this.m_draftIsMale, this.m_draftEntries, "");
    };
  }

  public func RotatePreview(deltaDeg: Float) -> Void {
    if IsDefined(this.m_previewCtrl) {
      this.m_previewCtrl.Rotate(deltaDeg);
      this.m_currentYaw += deltaDeg;
    };
  }

  public func ResetPreviewView() -> Void {
    if IsDefined(this.m_previewCtrl) && AbsF(this.m_currentYaw) > 0.01 {
      this.m_previewCtrl.Rotate(-this.m_currentYaw);
      this.m_currentYaw = 0.0;
    };
    this.m_currentZoom = 1.0;
    if IsDefined(this.m_previewImage) {
      this.m_previewImage.SetScale(Vector2(1.0, 1.0));
    };
  }

  public func ZoomPreview(delta: Float) -> Void {
    this.m_currentZoom = ClampF(this.m_currentZoom + delta, 0.70, 2.00);
    if IsDefined(this.m_previewImage) {
      this.m_previewImage.SetScale(Vector2(this.m_currentZoom, this.m_currentZoom));
    };
  }

  public func CommitDraftToWindow() -> Void {
    let fhSys = FashionHouseSystem.GetInstance(this.GetGameInstance());
    if IsDefined(fhSys) {
      fhSys.ApplyDraftToWindow(
        this.m_targetWindowIdx,
        this.m_draftIsMale,
        this.m_draftFinishIndex,
        this.m_draftPoseIndex,
        this.m_draftEntries
      );
    };
    this.ClosePreview();
  }
}

@wrapMethod(WardrobeSetPreviewGameController)
protected cb func OnInitialize() -> Bool {
  let player = this.GetPlayerControlledObject();
  if IsDefined(player) {
    let prev = FHPreviewSystem.GetInstance(player.GetGame());
    if IsDefined(prev) && prev.IsActive() {
      this.fhPreviewOwned = true;
    };
  };

  let res = wrappedMethod();

  if this.fhPreviewOwned && IsDefined(player) {
    let prev = FHPreviewSystem.GetInstance(player.GetGame());
    if IsDefined(prev) {
      prev.AttachPreviewController(this);
    };
  };
  return res;
}

@wrapMethod(WardrobeSetPreviewGameController)
protected cb func OnPreviewInitialized() -> Bool {
  let res = wrappedMethod();
  if this.fhPreviewOwned {
    let player = this.GetPlayerControlledObject();
    if IsDefined(player) {
      let prev = FHPreviewSystem.GetInstance(player.GetGame());
      if IsDefined(prev) {
        prev.OnPreviewPuppetReady();
      };
    };
  };
  return res;
}

@wrapMethod(WardrobeSetPreviewGameController)
protected cb func OnGlobalRelease(e: ref<inkPointerEvent>) -> Bool {
  // Let FashionHousePopup handle ESC / cancel so both popups always close cleanly together
  if this.fhPreviewOwned && e.IsAction(n"cancel") {
    return false;
  };
  return wrappedMethod(e);
}

@wrapMethod(WardrobeSetPreviewGameController)
protected cb func OnUninitialize() -> Bool {
  if this.fhPreviewOwned {
    this.fhPreviewOwned = false;
    let player = this.GetPlayerControlledObject();
    if IsDefined(player) {
      let prev = FHPreviewSystem.GetInstance(player.GetGame());
      if IsDefined(prev) {
        prev.DetachPreviewController(this);
      };
    };
  };
  return wrappedMethod();
}
