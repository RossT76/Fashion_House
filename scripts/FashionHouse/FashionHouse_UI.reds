// Fashion House — Native Codeware InkUI Stylist Menu (High-Fashion Neo-Kitsch)
// Docked on the right side with no blur/time dilation so you watch the 4 Window Mannequins update live.

module FashionHouse.UI
import Codeware.UI.*
import EquipmentEx.*
import FashionHouse.Catalog.*
import FashionHouse.Mannequins.*

public class FashionHouseMenuSystem extends ScriptableSystem {
  private let m_gameController: wref<inkGameController>;
  private let m_activePopup: wref<FashionHousePopup>;

  public static func GetInstance(gi: GameInstance) -> ref<FashionHouseMenuSystem> {
    return GameInstance.GetScriptableSystemsContainer(gi).Get(n"FashionHouse.UI.FashionHouseMenuSystem") as FashionHouseMenuSystem;
  }

  public func SetGameController(ctrl: wref<inkGameController>) -> Void {
    this.m_gameController = ctrl;
  }

  public func IsMenuOpen() -> Bool {
    return IsDefined(this.m_activePopup);
  }

  public func OpenForMannequin(mannequinIdx: Int32) -> Void {
    if IsDefined(this.m_activePopup) {
      this.m_activePopup.Close();
      this.m_activePopup = null;
    };
    if IsDefined(this.m_gameController) {
      let popup = FashionHousePopup.CreateForMannequin(mannequinIdx);
      this.m_activePopup = popup;
      popup.Open(this.m_gameController);
    };
  }

  public func ToggleStylistMenu() -> Void {
    if IsDefined(this.m_activePopup) {
      this.m_activePopup.Close();
      this.m_activePopup = null;
      return;
    };
    if IsDefined(this.m_gameController) {
      let popup = FashionHousePopup.Create();
      this.m_activePopup = popup;
      popup.Open(this.m_gameController);
    };
  }

  public func ClearActivePopup() -> Void {
    this.m_activePopup = null;
  }
}

@wrapMethod(gameuiInGameMenuGameController)
protected cb func OnInitialize() -> Bool {
  let res = wrappedMethod();
  let player = this.GetPlayerControlledObject();
  if IsDefined(player) {
    let menuSys = FashionHouseMenuSystem.GetInstance(player.GetGame());
    if IsDefined(menuSys) {
      menuSys.SetGameController(this);
    };
  };
  return res;
}

public class FHBorder extends inkBorder {}

public class FHActionButton {
  public let root: ref<inkCanvas>;
  public let bg: ref<inkRectangle>;
  public let border: ref<FHBorder>;
  public let label: ref<inkText>;
  public let actionTag: String;
  public let actionArg: Int32;
  public let actionStr: String;

  public static func Make(
    parent: ref<inkCompoundWidget>,
    text: String,
    w: Float,
    h: Float,
    fontSize: Int32,
    tag: String,
    arg: Int32,
    argStr: String,
    active: Bool,
    target: ref<IScriptable>,
    callbackName: CName
  ) -> ref<FHActionButton> {
    let b = new FHActionButton();
    b.actionTag = tag;
    b.actionArg = arg;
    b.actionStr = argStr;

    let root = new inkCanvas();
    root.SetName(StringToName(tag + "_" + ToString(arg)));
    root.SetSize(w, h);
    root.SetInteractive(true);
    root.Reparent(parent);

    let bg = new inkRectangle();
    bg.SetAnchor(inkEAnchor.Fill);
    if active {
      bg.SetTintColor(HDRColor(0.83, 0.69, 0.22, 1.0)); // Champagne Gold
      bg.SetOpacity(0.28);
    } else {
      bg.SetTintColor(HDRColor(0.08, 0.07, 0.10, 1.0)); // Deep Obsidian
      bg.SetOpacity(0.90);
    };
    bg.Reparent(root);

    let border = new FHBorder();
    border.SetAnchor(inkEAnchor.Fill);
    border.SetThickness(active ? 2.0 : 1.0);
    if active {
      border.SetTintColor(HDRColor(0.88, 0.74, 0.30, 1.0));
    } else {
      border.SetTintColor(HDRColor(0.45, 0.38, 0.22, 1.0));
    };
    border.SetOpacity(active ? 0.95 : 0.55);
    border.Reparent(root);

    let lbl = new inkText();
    lbl.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
    lbl.SetFontStyle(active ? n"Semi-Bold" : n"Medium");
    lbl.SetFontSize(fontSize);
    lbl.SetTintColor(active ? HDRColor(0.98, 0.94, 0.84, 1.0) : HDRColor(0.86, 0.82, 0.74, 1.0));
    lbl.SetAnchor(inkEAnchor.Fill);
    lbl.SetHorizontalAlignment(textHorizontalAlignment.Center);
    lbl.SetVerticalAlignment(textVerticalAlignment.Center);
    lbl.SetText(text);
    lbl.Reparent(root);

    root.RegisterToCallback(n"OnRelease", target, callbackName);

    b.root = root;
    b.bg = bg;
    b.border = border;
    b.label = lbl;
    return b;
  }
}

public class FashionHousePopup extends InGamePopup {
  private let m_sys: ref<FashionHouseSystem>;
  private let m_catalog: ref<FHCatalog>;
  private let m_panel: wref<inkVerticalPanel>;
  private let m_searchInput: ref<HubTextInput>;
  private let m_buttons: array<ref<FHActionButton>>;

  // UI State
  private let m_selectedMannequin: Int32;
  private let m_category: Int32;
  private let m_brandIndex: Int32;
  private let m_favoritesOnly: Bool;
  private let m_searchQuery: String;
  private let m_page: Int32;
  private let m_viewMode: Int32; // 0 = Catalog, 1 = Lookbooks, 2 = Slot Override
  private let m_overrideItemStr: String;
  private let m_overrideItemName: String;
  private let m_filtered: array<ref<FHClothingItem>>;

  private let m_initialMannequin: Int32;

  public static func Create() -> ref<FashionHousePopup> {
    let self = new FashionHousePopup();
    self.m_initialMannequin = -1;
    return self;
  }

  public static func CreateForMannequin(mannequinIdx: Int32) -> ref<FashionHousePopup> {
    let self = new FashionHousePopup();
    self.m_initialMannequin = mannequinIdx;
    return self;
  }

  // Codeware shows no mouse pointer unless the popup asks for one; without this nothing in the menu can be clicked
  public func UseCursor() -> Bool {
    return true;
  }

  // Keep world unblurred, un-blacked-out, and live so player watches mannequins dress in real time
  protected func SetBackgroundBlur() -> Void {}
  protected func ResetBackgroundBlur() -> Void {}
  protected func SetTimeDilation() -> Void {}
  protected func ResetTimeDilation() -> Void {}

  protected func SetUIContext() -> Void {
    let uiSystem: ref<UISystem> = GameInstance.GetUISystem(this.GetGame());
    uiSystem.PushGameContext(UIGameContext.ModalPopup);
    // Intentionally omit RequestNewVisualState(n"inkModalPopupState") so the 3D world does not turn black
  }

  protected func ResetUIContext() -> Void {
    let uiSystem: ref<UISystem> = GameInstance.GetUISystem(this.GetGame());
    uiSystem.PopGameContext(UIGameContext.ModalPopup);
  }

  protected func CreateVignette() -> Void {
    // No dark vignette covering the mannequins
  }

  protected func CreateContainer() -> Void {
    let container = new inkCanvas();
    container.SetName(n"fh_container");
    container.SetAnchor(inkEAnchor.TopRight);
    container.SetAnchorPoint(Vector2(1.0, 0.0));
    container.SetMargin(inkMargin(0.0, 60.0, 50.0, 0.0));
    container.SetSize(Vector2(980.0, 960.0));
    container.Reparent(this.GetRootCompoundWidget());
    this.m_container = container;
    this.SetContainerWidget(container);
  }

  protected cb func OnCreate() -> Void {
    super.OnCreate();

    let bg = new inkRectangle();
    bg.SetAnchor(inkEAnchor.Fill);
    bg.SetTintColor(HDRColor(0.05, 0.04, 0.06, 1.0));
    bg.SetOpacity(0.92);
    bg.Reparent(this.m_container);

    let frame = new FHBorder();
    frame.SetAnchor(inkEAnchor.Fill);
    frame.SetThickness(2.5);
    frame.SetTintColor(HDRColor(0.83, 0.69, 0.22, 1.0)); // Neo-kitsch gold frame
    frame.SetOpacity(0.85);
    frame.Reparent(this.m_container);

    let panel = new inkVerticalPanel();
    panel.SetAnchor(inkEAnchor.Fill);
    panel.SetMargin(inkMargin(20.0, 18.0, 20.0, 18.0));
    panel.SetChildMargin(inkMargin(0.0, 0.0, 0.0, 8.0));
    panel.Reparent(this.m_container);
    this.m_panel = panel;
  }

  protected cb func OnShow() -> Void {
    super.OnShow();
    this.m_sys = FashionHouseSystem.GetInstance(this.GetGame());
    this.m_catalog = this.m_sys.GetCatalog();
    if this.m_initialMannequin >= 0 && this.m_initialMannequin < 4 {
      this.m_selectedMannequin = this.m_initialMannequin;
    } else {
      this.m_selectedMannequin = this.m_sys.GetNearestPanelIndex();
    };
    this.m_category = 0;
    this.m_brandIndex = 0;
    this.m_favoritesOnly = false;
    this.m_searchQuery = "";
    this.m_page = 0;
    this.m_viewMode = 0;

    this.RefreshFiltered();
    this.RebuildUI();
  }

  protected cb func OnHide() -> Void {
    super.OnHide();
    let menuSys = FashionHouseMenuSystem.GetInstance(this.GetGame());
    if IsDefined(menuSys) {
      menuSys.ClearActivePopup();
    };
  }

  private func RefreshFiltered() -> Void {
    let brands = this.m_catalog.GetBrands();
    let brand = "ALL BRANDS";
    if this.m_brandIndex >= 0 && this.m_brandIndex < ArraySize(brands) {
      brand = brands[this.m_brandIndex];
    };
    this.m_filtered = this.m_catalog.Filter(this.m_category, brand, this.m_searchQuery, this.m_favoritesOnly);
    let pageSize = 10;
    let maxPage = (ArraySize(this.m_filtered) - 1) / pageSize;
    if maxPage < 0 { maxPage = 0; };
    if this.m_page > maxPage { this.m_page = maxPage; };
    if this.m_page < 0 { this.m_page = 0; };
  }

  private func AddBtn(parent: ref<inkCompoundWidget>, text: String, w: Float, h: Float, fontSize: Int32, tag: String, arg: Int32, argStr: String, active: Bool) -> Void {
    let b = FHActionButton.Make(parent, text, w, h, fontSize, tag, arg, argStr, active, this, n"OnFHButtonClick");
    ArrayPush(this.m_buttons, b);
  }

  private func MakeRow(spacing: Float) -> ref<inkHorizontalPanel> {
    let row = new inkHorizontalPanel();
    row.SetChildMargin(inkMargin(0.0, 0.0, spacing, 0.0));
    row.Reparent(this.m_panel);
    return row;
  }

  private func RebuildUI() -> Void {
    this.m_panel.RemoveAllChildren();
    ArrayClear(this.m_buttons);

    let m = this.m_sys.GetMannequin(this.m_selectedMannequin);
    let genderLabel = (IsDefined(m) && m.isMale) ? "MASC" : "FEM";

    // Header
    let hdr = this.MakeRow(12.0);
    let title = new inkText();
    title.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
    title.SetFontStyle(n"Bold");
    title.SetFontSize(34);
    title.SetTintColor(HDRColor(0.90, 0.76, 0.30, 1.0));
    title.SetText(s"FASHION HOUSE  |  WINDOW STYLIST  (\(this.m_catalog.GetTotalCount()) ITEMS)");
    title.SetSize(780.0, 40.0);
    title.Reparent(hdr);

    this.AddBtn(hdr, "CLOSE", 120.0, 38.0, 22, "close", 0, "", false);

    // Row 1: Display Panel / Mannequin Selector + Rig / Finish / Pose / Strip / Lookbooks
    let r1 = this.MakeRow(5.0);
    let i = 0;
    while i < 4 {
      this.AddBtn(r1, s"P\(i + 1)", 68.0, 40.0, 20, "mannequin", i, "", this.m_selectedMannequin == i);
      i += 1;
    };
    let finishLabel = IsDefined(m) ? FashionHouseSystem.GetFinishName(m.finishIndex) : "WHITE";
    let poseLabel = IsDefined(m) ? FashionHouseSystem.GetPoseName(m.poseIndex) : "FRONT";
    this.AddBtn(r1, s"RIG: \(genderLabel)", 110.0, 40.0, 18, "gender", 0, "", false);
    this.AddBtn(r1, s"MAT: \(finishLabel)", 140.0, 40.0, 18, "finish", 0, "", false);
    this.AddBtn(r1, s"POSE: \(poseLabel)", 150.0, 40.0, 18, "pose", 0, "", false);
    this.AddBtn(r1, "STRIP", 82.0, 40.0, 18, "strip", 0, "", false);
    this.AddBtn(r1, "LOOKS", 104.0, 40.0, 18, "mode_lb", 0, "", this.m_viewMode == 1);

    // Mode 1: Lookbook Manager
    if this.m_viewMode == 1 {
      this.BuildLookbookView();
      return;
    };

    // Mode 2: Full EquipmentEx Slot Override Picker
    if this.m_viewMode == 2 {
      this.BuildSlotOverrideView();
      return;
    };

    // Row 2: Search Input + Brand Filter
    let r2 = this.MakeRow(8.0);
    let searchBox = HubTextInput.Create();
    searchBox.SetDefaultText("Search clothes, IDs, or brands...");
    searchBox.SetText(this.m_searchQuery);
    searchBox.SetWidth(420.0);
    searchBox.Reparent(r2);
    this.m_searchInput = searchBox;

    this.AddBtn(r2, "SEARCH", 105.0, 42.0, 20, "search_go", 0, "", false);
    this.AddBtn(r2, "CLR", 65.0, 42.0, 20, "search_clr", 0, "", false);

    let brands = this.m_catalog.GetBrands();
    let curBrand = (this.m_brandIndex >= 0 && this.m_brandIndex < ArraySize(brands)) ? brands[this.m_brandIndex] : "ALL BRANDS";
    if StrLen(curBrand) > 18 {
      curBrand = StrLeft(curBrand, 17) + ".";
    };
    this.AddBtn(r2, "<", 42.0, 42.0, 22, "brand_prev", 0, "", false);
    this.AddBtn(r2, curBrand, 220.0, 42.0, 18, "brand_next", 0, "", this.m_brandIndex > 0);
    this.AddBtn(r2, ">", 42.0, 42.0, 22, "brand_next", 0, "", false);

    // Row 3: 7 Clean Categories + Favourites
    let r3 = this.MakeRow(6.0);
    let c = 0;
    while c <= 7 {
      this.AddBtn(r3, FHSlotHelper.GetCategoryName(c), 96.0, 36.0, 19, "cat", c, "", !this.m_favoritesOnly && this.m_category == c);
      c += 1;
    };
    this.AddBtn(r3, "FAV", 110.0, 36.0, 19, "fav_only", 0, "", this.m_favoritesOnly);

    // Paginated Clothing List (10 items/page)
    let pageSize = 10;
    let total = ArraySize(this.m_filtered);
    let totalPages = total > 0 ? ((total - 1) / pageSize) + 1 : 1;
    let startIdx = this.m_page * pageSize;
    let endIdx = startIdx + pageSize;
    if endIdx > total { endIdx = total; };

    let idx = startIdx;
    while idx < endIdx {
      let item = this.m_filtered[idx];
      let row = this.MakeRow(6.0);
      let isFav = this.m_catalog.IsFavorite(item.idStr);
      let slotShort = FHSlotHelper.GetSlotShortName(item.defaultSlot);
      let labelText = s"\(item.displayName)   [\(slotShort) | \(item.brand)]";
      if StrLen(labelText) > 64 {
        labelText = StrLeft(labelText, 63) + ".";
      };
      this.AddBtn(row, labelText, 725.0, 38.0, 20, "equip", idx, item.idStr, false);
      this.AddBtn(row, "SLOT", 95.0, 38.0, 18, "slot_pick", idx, item.idStr, false);
      this.AddBtn(row, isFav ? "FAV" : "+", 65.0, 38.0, 18, "fav_toggle", idx, item.idStr, isFav);
      idx += 1;
    };

    // Pagination bar
    let pRow = this.MakeRow(12.0);
    this.AddBtn(pRow, "< PREV", 130.0, 36.0, 20, "page_prev", 0, "", false);
    let pText = new inkText();
    pText.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
    pText.SetFontSize(22);
    pText.SetTintColor(HDRColor(0.86, 0.82, 0.74, 1.0));
    pText.SetHorizontalAlignment(textHorizontalAlignment.Center);
    pText.SetVerticalAlignment(textVerticalAlignment.Center);
    pText.SetSize(380.0, 36.0);
    pText.SetText(s"PAGE \(this.m_page + 1) / \(totalPages)   (\(total) MATCHES)");
    pText.Reparent(pRow);
    this.AddBtn(pRow, "NEXT >", 130.0, 36.0, 20, "page_next", 0, "", false);
    this.AddBtn(pRow, "SAVE LOOK", 180.0, 36.0, 20, "save_lb", 0, "", false);

    // Currently Equipped strip
    let eqTitle = new inkText();
    eqTitle.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
    eqTitle.SetFontStyle(n"Semi-Bold");
    eqTitle.SetFontSize(20);
    eqTitle.SetTintColor(HDRColor(0.90, 0.76, 0.30, 1.0));
    eqTitle.SetText(s"EQUIPPED ON WINDOW \(this.m_selectedMannequin + 1) (CLICK TO REMOVE):");
    eqTitle.Reparent(this.m_panel);

    if IsDefined(m) {
      let eqRow = this.MakeRow(6.0);
      let shown = 0;
      let ei = 0;
      while ei < ArraySize(m.entries) && shown < 10 {
        if shown == 5 {
          eqRow = this.MakeRow(6.0);
        };
        let ent = m.entries[ei];
        let shortS = FHSlotHelper.GetSlotShortName(ent.slotID);
        this.AddBtn(eqRow, s"× \(shortS)", 180.0, 34.0, 17, "unequip", ei, ent.slotStr, true);
        shown += 1;
        ei += 1;
      };
    };
  }

  private func BuildLookbookView() -> Void {
    let topRow = this.MakeRow(10.0);
    this.AddBtn(topRow, "< BACK TO CATALOG", 260.0, 40.0, 21, "mode_cat", 0, "", false);
    this.AddBtn(topRow, s"+ SAVE WINDOW \(this.m_selectedMannequin + 1) AS LOOK", 340.0, 40.0, 21, "save_lb", 0, "", true);

    let lbs = this.m_sys.GetLookbooks();
    if ArraySize(lbs) == 0 {
      let empty = new inkText();
      empty.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
      empty.SetFontSize(24);
      empty.SetTintColor(HDRColor(0.75, 0.72, 0.65, 1.0));
      empty.SetText("No saved Lookbooks yet. Dress a window mannequin and click SAVE LOOK.");
      empty.Reparent(this.m_panel);
      return;
    };

    let i = 0;
    while i < ArraySize(lbs) && i < 14 {
      let lb = lbs[i];
      let rig = lb.isMale ? "MASC" : "FEM";
      let row = this.MakeRow(8.0);
      this.AddBtn(row, s"APPLY: \(lb.name)  [\(rig) | \(ArraySize(lb.entries)) pieces]", 760.0, 40.0, 21, "apply_lb", i, "", false);
      this.AddBtn(row, "DELETE", 130.0, 40.0, 20, "del_lb", i, "", false);
      i += 1;
    };
  }

  private func BuildSlotOverrideView() -> Void {
    let topRow = this.MakeRow(10.0);
    this.AddBtn(topRow, "< BACK TO CATALOG", 240.0, 38.0, 20, "mode_cat", 0, "", false);
    let lbl = new inkText();
    lbl.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
    lbl.SetFontSize(22);
    lbl.SetTintColor(HDRColor(0.95, 0.88, 0.70, 1.0));
    lbl.SetText(s"PICK EQUIPMENTEX SLOT FOR: \(this.m_overrideItemName)");
    lbl.Reparent(topRow);

    let allSlots = FHSlotHelper.GetAllOutfitSlotIDs();
    let row = this.MakeRow(6.0);
    let col = 0;
    let i = 0;
    while i < ArraySize(allSlots) {
      if col == 5 {
        row = this.MakeRow(6.0);
        col = 0;
      };
      let sid = allSlots[i];
      let sName = FHSlotHelper.GetSlotShortName(sid);
      this.AddBtn(row, sName, 180.0, 34.0, 16, "equip_override", i, TDBID.ToStringDEBUG(sid), false);
      col += 1;
      i += 1;
    };
  }

  protected cb func OnFHButtonClick(evt: ref<inkPointerEvent>) -> Bool {
    if !evt.IsAction(n"click") {
      return false;
    };
    let targetWidget = evt.GetCurrentTarget();
    let clicked: ref<FHActionButton> = null;
    for b in this.m_buttons {
      let btn: wref<inkWidget> = b.root;
      if Equals(btn, targetWidget) {
        clicked = b;
        break;
      };
    };
    if !IsDefined(clicked) {
      return false;
    };

    let tag = clicked.actionTag;
    if Equals(tag, "close") {
      this.Close();
      return true;
    };
    if Equals(tag, "mannequin") {
      this.m_selectedMannequin = clicked.actionArg;
      this.RebuildUI();
      return true;
    };
    if Equals(tag, "gender") {
      this.m_sys.ToggleMannequinGender(this.m_selectedMannequin);
      this.RebuildUI();
      return true;
    };
    if Equals(tag, "finish") {
      this.m_sys.CycleMannequinFinish(this.m_selectedMannequin);
      this.RebuildUI();
      return true;
    };
    if Equals(tag, "pose") {
      this.m_sys.CycleMannequinPose(this.m_selectedMannequin);
      this.RebuildUI();
      return true;
    };
    if Equals(tag, "strip") {
      this.m_sys.StripMannequin(this.m_selectedMannequin);
      this.RebuildUI();
      return true;
    };
    if Equals(tag, "mode_lb") {
      this.m_viewMode = this.m_viewMode == 1 ? 0 : 1;
      this.RebuildUI();
      return true;
    };
    if Equals(tag, "mode_cat") {
      this.m_viewMode = 0;
      this.RebuildUI();
      return true;
    };
    if Equals(tag, "search_go") {
      if IsDefined(this.m_searchInput) {
        this.m_searchQuery = this.m_searchInput.GetText();
      };
      this.m_page = 0;
      this.RefreshFiltered();
      this.RebuildUI();
      return true;
    };
    if Equals(tag, "search_clr") {
      this.m_searchQuery = "";
      this.m_page = 0;
      this.RefreshFiltered();
      this.RebuildUI();
      return true;
    };
    if Equals(tag, "brand_next") {
      let brands = this.m_catalog.GetBrands();
      if ArraySize(brands) > 0 {
        this.m_brandIndex = (this.m_brandIndex + 1) % ArraySize(brands);
      };
      this.m_page = 0;
      this.RefreshFiltered();
      this.RebuildUI();
      return true;
    };
    if Equals(tag, "brand_prev") {
      let brands = this.m_catalog.GetBrands();
      if ArraySize(brands) > 0 {
        this.m_brandIndex = this.m_brandIndex - 1;
        if this.m_brandIndex < 0 { this.m_brandIndex = ArraySize(brands) - 1; };
      };
      this.m_page = 0;
      this.RefreshFiltered();
      this.RebuildUI();
      return true;
    };
    if Equals(tag, "cat") {
      this.m_favoritesOnly = false;
      this.m_category = clicked.actionArg;
      this.m_page = 0;
      this.RefreshFiltered();
      this.RebuildUI();
      return true;
    };
    if Equals(tag, "fav_only") {
      this.m_favoritesOnly = !this.m_favoritesOnly;
      this.m_page = 0;
      this.RefreshFiltered();
      this.RebuildUI();
      return true;
    };
    if Equals(tag, "page_prev") {
      if this.m_page > 0 { this.m_page -= 1; };
      this.RebuildUI();
      return true;
    };
    if Equals(tag, "page_next") {
      this.m_page += 1;
      this.RefreshFiltered();
      this.RebuildUI();
      return true;
    };
    if Equals(tag, "equip") {
      if clicked.actionArg >= 0 && clicked.actionArg < ArraySize(this.m_filtered) {
        let item = this.m_filtered[clicked.actionArg];
        this.m_sys.EquipItem(this.m_selectedMannequin, item.defaultSlot, item.idStr);
        this.RebuildUI();
      };
      return true;
    };
    if Equals(tag, "slot_pick") {
      if clicked.actionArg >= 0 && clicked.actionArg < ArraySize(this.m_filtered) {
        let item = this.m_filtered[clicked.actionArg];
        this.m_overrideItemStr = item.idStr;
        this.m_overrideItemName = item.displayName;
        this.m_viewMode = 2;
        this.RebuildUI();
      };
      return true;
    };
    if Equals(tag, "equip_override") {
      let sid = TDBID.Create(clicked.actionStr);
      if TDBID.IsValid(sid) && NotEquals(this.m_overrideItemStr, "") {
        this.m_sys.EquipItem(this.m_selectedMannequin, sid, this.m_overrideItemStr);
      };
      this.m_viewMode = 0;
      this.RebuildUI();
      return true;
    };
    if Equals(tag, "fav_toggle") {
      this.m_catalog.ToggleFavorite(clicked.actionStr);
      if this.m_favoritesOnly {
        this.RefreshFiltered();
      };
      this.RebuildUI();
      return true;
    };
    if Equals(tag, "unequip") {
      let sid = TDBID.Create(clicked.actionStr);
      if TDBID.IsValid(sid) {
        this.m_sys.UnequipSlot(this.m_selectedMannequin, sid);
        this.RebuildUI();
      };
      return true;
    };
    if Equals(tag, "save_lb") {
      this.m_sys.SaveLookbookFromMannequin(this.m_selectedMannequin, "");
      this.m_viewMode = 1;
      this.RebuildUI();
      return true;
    };
    if Equals(tag, "apply_lb") {
      this.m_sys.ApplyLookbookToMannequin(this.m_selectedMannequin, clicked.actionArg);
      this.m_viewMode = 0;
      this.RebuildUI();
      return true;
    };
    if Equals(tag, "del_lb") {
      this.m_sys.DeleteLookbook(clicked.actionArg);
      this.RebuildUI();
      return true;
    };

    return false;
  }
}
