// Fashion House — Native Codeware InkUI Clothing Designer (High-Fashion Neo-Kitsch)
// Left half stays open to frame the front-facing, rotatable 3D preview mannequin with turntable controls;
// Right half hosts the icon-enabled 30,000+ item catalog with Draft -> Apply / Cancel / Lookbook flow.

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

public abstract class FHIconHelper {
  // Lazily resolves a single clothing item's UIIcon_Record (only called for the 8 visible rows on the current page)
  public static func ResolveClothingIcon(tid: TweakDBID, isMale: Bool) -> ref<UIIcon_Record> {
    let itemRec = TweakDBInterface.GetItemRecord(tid);
    if !IsDefined(itemRec) {
      return null;
    };
    let path = itemRec.IconPath();
    if StrLen(path) > 0 {
      let byPath = TweakDBInterface.GetUIIconRecord(TDBID.Create("UIIcon." + path));
      if IsDefined(byPath) {
        return byPath;
      };
    };
    let resolver = IconsNameResolver.GetIconsNameResolver();
    if IsDefined(resolver) {
      let name = NameToString(resolver.TranslateItemToIconName(tid, isMale));
      if StrLen(name) > 0 && NotEquals(name, "None") {
        let byName = TweakDBInterface.GetUIIconRecord(TDBID.Create("UIIcon." + name));
        if IsDefined(byName) {
          return byName;
        };
      };
    };
    return itemRec.Icon();
  }
}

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
      bg.SetOpacity(0.30);
    } else {
      bg.SetTintColor(HDRColor(0.08, 0.07, 0.10, 1.0)); // Deep Obsidian
      bg.SetOpacity(0.90);
    };
    bg.Reparent(root);

    let border = new FHBorder();
    border.SetAnchor(inkEAnchor.Fill);
    border.SetThickness(active ? 2.0 : 1.0);
    if active {
      border.SetTintColor(HDRColor(0.92, 0.78, 0.32, 1.0));
    } else {
      border.SetTintColor(HDRColor(0.45, 0.38, 0.22, 1.0));
    };
    border.SetOpacity(active ? 0.95 : 0.55);
    border.Reparent(root);

    let lbl = new inkText();
    lbl.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
    lbl.SetFontStyle(active ? n"Semi-Bold" : n"Medium");
    lbl.SetFontSize(fontSize);
    lbl.SetTintColor(active ? HDRColor(0.99, 0.95, 0.84, 1.0) : HDRColor(0.86, 0.82, 0.74, 1.0));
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

  // Taller catalog item button with a lazy-loaded 48x48 clothing preview icon on the left
  public static func MakeItemRow(
    parent: ref<inkCompoundWidget>,
    titleText: String,
    subText: String,
    iconRec: ref<UIIcon_Record>,
    w: Float,
    h: Float,
    tag: String,
    arg: Int32,
    argStr: String,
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
    bg.SetTintColor(HDRColor(0.08, 0.07, 0.10, 1.0));
    bg.SetOpacity(0.92);
    bg.Reparent(root);

    let border = new FHBorder();
    border.SetAnchor(inkEAnchor.Fill);
    border.SetThickness(1.0);
    border.SetTintColor(HDRColor(0.45, 0.38, 0.22, 1.0));
    border.SetOpacity(0.55);
    border.Reparent(root);

    // Left 46x46 preview icon frame
    let thumbBox = new inkCanvas();
    thumbBox.SetSize(46.0, 46.0);
    thumbBox.SetMargin(inkMargin(6.0, 4.0, 0.0, 0.0));
    thumbBox.Reparent(root);

    let thumbBg = new inkRectangle();
    thumbBg.SetAnchor(inkEAnchor.Fill);
    thumbBg.SetTintColor(HDRColor(0.04, 0.03, 0.05, 1.0));
    thumbBg.SetOpacity(0.95);
    thumbBg.Reparent(thumbBox);

    let thumbBorder = new FHBorder();
    thumbBorder.SetAnchor(inkEAnchor.Fill);
    thumbBorder.SetThickness(1.0);
    thumbBorder.SetTintColor(HDRColor(0.65, 0.54, 0.24, 1.0));
    thumbBorder.SetOpacity(0.60);
    thumbBorder.Reparent(thumbBox);

    if IsDefined(iconRec) {
      let img = new inkImage();
      img.SetAnchor(inkEAnchor.Fill);
      img.SetMargin(inkMargin(2.0, 2.0, 2.0, 2.0));
      img.SetContentHAlign(inkEHorizontalAlign.Center);
      img.SetContentVAlign(inkEVerticalAlign.Center);
      img.SetTileHAlign(inkEHorizontalAlign.Center);
      img.SetTileVAlign(inkEVerticalAlign.Center);
      img.SetFitToContent(false);
      img.SetAtlasResource(iconRec.AtlasResourcePath());
      img.SetTexturePart(iconRec.AtlasPartName());
      img.Reparent(thumbBox);
    } else {
      let fallback = new inkText();
      fallback.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
      fallback.SetFontStyle(n"Bold");
      fallback.SetFontSize(18);
      fallback.SetTintColor(HDRColor(0.65, 0.54, 0.24, 1.0));
      fallback.SetAnchor(inkEAnchor.Fill);
      fallback.SetHorizontalAlignment(textHorizontalAlignment.Center);
      fallback.SetVerticalAlignment(textVerticalAlignment.Center);
      fallback.SetText("FH");
      fallback.Reparent(thumbBox);
    };

    // Item name (top line)
    let lbl = new inkText();
    lbl.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
    lbl.SetFontStyle(n"Semi-Bold");
    lbl.SetFontSize(21);
    lbl.SetTintColor(HDRColor(0.95, 0.92, 0.85, 1.0));
    lbl.SetMargin(inkMargin(62.0, 5.0, 10.0, 0.0));
    lbl.SetSize(w - 72.0, 24.0);
    lbl.SetText(titleText);
    lbl.Reparent(root);

    // Slot + Brand subtitle (bottom line)
    let sub = new inkText();
    sub.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
    sub.SetFontStyle(n"Medium");
    sub.SetFontSize(16);
    sub.SetTintColor(HDRColor(0.76, 0.65, 0.34, 1.0));
    sub.SetMargin(inkMargin(62.0, 29.0, 10.0, 0.0));
    sub.SetSize(w - 72.0, 20.0);
    sub.SetText(subText);
    sub.Reparent(root);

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
  private let m_turntablePanel: wref<inkVerticalPanel>;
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

  // Keep world unblurred, un-blacked-out, and live so the player inspects the front-facing preview model in real time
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
    // No dark vignette covering the preview model
  }

  protected func CreateContainer() -> Void {
    let root = this.GetRootCompoundWidget();

    // Right-hand Clothing Designer panel
    let container = new inkCanvas();
    container.SetName(n"fh_container");
    container.SetAnchor(inkEAnchor.TopRight);
    container.SetAnchorPoint(Vector2(1.0, 0.0));
    container.SetMargin(inkMargin(0.0, 42.0, 46.0, 0.0));
    container.SetSize(Vector2(980.0, 995.0));
    container.Reparent(root);
    this.m_container = container;
    this.SetContainerWidget(container);

    // Bottom-left Preview Turntable bar (leaves the left viewport wide open to view the model)
    let ttBox = new inkCanvas();
    ttBox.SetName(n"fh_turntable");
    ttBox.SetAnchor(inkEAnchor.BottomLeft);
    ttBox.SetAnchorPoint(Vector2(0.0, 1.0));
    ttBox.SetMargin(inkMargin(46.0, 0.0, 0.0, 46.0));
    ttBox.SetSize(Vector2(690.0, 96.0));
    ttBox.Reparent(root);

    let ttBg = new inkRectangle();
    ttBg.SetAnchor(inkEAnchor.Fill);
    ttBg.SetTintColor(HDRColor(0.05, 0.04, 0.06, 1.0));
    ttBg.SetOpacity(0.88);
    ttBg.Reparent(ttBox);

    let ttBorder = new FHBorder();
    ttBorder.SetAnchor(inkEAnchor.Fill);
    ttBorder.SetThickness(2.0);
    ttBorder.SetTintColor(HDRColor(0.83, 0.69, 0.22, 1.0));
    ttBorder.SetOpacity(0.80);
    ttBorder.Reparent(ttBox);

    let ttPanel = new inkVerticalPanel();
    ttPanel.SetAnchor(inkEAnchor.Fill);
    ttPanel.SetMargin(inkMargin(14.0, 10.0, 14.0, 10.0));
    ttPanel.SetChildMargin(inkMargin(0.0, 0.0, 0.0, 6.0));
    ttPanel.Reparent(ttBox);
    this.m_turntablePanel = ttPanel;
  }

  protected cb func OnCreate() -> Void {
    super.OnCreate();

    let bg = new inkRectangle();
    bg.SetAnchor(inkEAnchor.Fill);
    bg.SetTintColor(HDRColor(0.05, 0.04, 0.06, 1.0));
    bg.SetOpacity(0.93);
    bg.Reparent(this.m_container);

    let frame = new FHBorder();
    frame.SetAnchor(inkEAnchor.Fill);
    frame.SetThickness(2.5);
    frame.SetTintColor(HDRColor(0.83, 0.69, 0.22, 1.0)); // Neo-kitsch gold frame
    frame.SetOpacity(0.88);
    frame.Reparent(this.m_container);

    let panel = new inkVerticalPanel();
    panel.SetAnchor(inkEAnchor.Fill);
    panel.SetMargin(inkMargin(20.0, 16.0, 20.0, 16.0));
    panel.SetChildMargin(inkMargin(0.0, 0.0, 0.0, 7.0));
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

    // Start draft preview session (turns mannequin to face V and snapshots backup for Cancel)
    this.m_sys.BeginPreviewSession(this.m_selectedMannequin);

    this.RefreshFiltered();
    this.RebuildUI();
  }

  protected cb func OnHide() -> Void {
    // If closed via ESC / without clicking Apply, safely revert the uncommitted draft
    if IsDefined(this.m_sys) && this.m_sys.IsPreviewSessionActive() {
      this.m_sys.CancelPreviewSession();
    };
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
    let pageSize = 8;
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

  private func BuildTurntableBar(m: ref<FHMannequinState>) -> Void {
    if !IsDefined(this.m_turntablePanel) {
      return;
    };
    this.m_turntablePanel.RemoveAllChildren();

    let genderLabel = (IsDefined(m) && m.isMale) ? "MASC" : "FEM";
    let finishLabel = IsDefined(m) ? FashionHouseSystem.GetFinishName(m.finishIndex) : "WHITE";
    let pieceCount = IsDefined(m) ? ArraySize(m.entries) : 0;

    let cap = new inkText();
    cap.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
    cap.SetFontStyle(n"Semi-Bold");
    cap.SetFontSize(20);
    cap.SetTintColor(HDRColor(0.90, 0.76, 0.30, 1.0));
    cap.SetText(s"PREVIEWING WINDOW \(this.m_selectedMannequin + 1)  •  \(genderLabel)  •  \(finishLabel)  •  \(pieceCount) PIECES");
    cap.Reparent(this.m_turntablePanel);

    let row = new inkHorizontalPanel();
    row.SetChildMargin(inkMargin(0.0, 0.0, 6.0, 0.0));
    row.Reparent(this.m_turntablePanel);

    this.AddBtn(row, "< -45", 104.0, 38.0, 20, "rot_l", 0, "", false);
    this.AddBtn(row, "FRONT", 106.0, 38.0, 20, "rot_front", 0, "", false);
    this.AddBtn(row, "SIDE L", 104.0, 38.0, 20, "rot_side_l", 0, "", false);
    this.AddBtn(row, "BACK", 104.0, 38.0, 20, "rot_back", 0, "", false);
    this.AddBtn(row, "SIDE R", 104.0, 38.0, 20, "rot_side_r", 0, "", false);
    this.AddBtn(row, "+45 >", 104.0, 38.0, 20, "rot_r", 0, "", false);
  }

  private func RebuildUI() -> Void {
    this.m_panel.RemoveAllChildren();
    ArrayClear(this.m_buttons);

    let m = this.m_sys.GetMannequin(this.m_selectedMannequin);
    let isMale = IsDefined(m) && m.isMale;
    let genderLabel = isMale ? "MASC" : "FEM";

    this.BuildTurntableBar(m);

    // Header
    let hdr = this.MakeRow(12.0);
    let title = new inkText();
    title.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
    title.SetFontStyle(n"Bold");
    title.SetFontSize(32);
    title.SetTintColor(HDRColor(0.90, 0.76, 0.30, 1.0));
    title.SetText(s"FASHION HOUSE  |  CLOTHING DESIGNER  (\(this.m_catalog.GetTotalCount()))");
    title.SetSize(780.0, 38.0);
    title.Reparent(hdr);

    this.AddBtn(hdr, "CANCEL", 120.0, 36.0, 20, "cancel", 0, "", false);

    // Row 1: Window Slot + Rig / Finish / Display Pose / Strip / Lookbooks
    let r1 = this.MakeRow(5.0);
    let i = 0;
    while i < 4 {
      this.AddBtn(r1, s"P\(i + 1)", 68.0, 38.0, 20, "mannequin", i, "", this.m_selectedMannequin == i);
      i += 1;
    };
    let finishLabel = IsDefined(m) ? FashionHouseSystem.GetFinishName(m.finishIndex) : "WHITE";
    let poseLabel = IsDefined(m) ? FashionHouseSystem.GetPoseName(m.poseIndex) : "FRONT";
    this.AddBtn(r1, s"RIG: \(genderLabel)", 110.0, 38.0, 18, "gender", 0, "", false);
    this.AddBtn(r1, s"MAT: \(finishLabel)", 140.0, 38.0, 18, "finish", 0, "", false);
    this.AddBtn(r1, s"POSE: \(poseLabel)", 150.0, 38.0, 18, "pose", 0, "", false);
    this.AddBtn(r1, "STRIP", 82.0, 38.0, 18, "strip", 0, "", false);
    this.AddBtn(r1, "LOOKS", 104.0, 38.0, 18, "mode_lb", 0, "", this.m_viewMode == 1);

    // Mode 1: Lookbook Manager
    if this.m_viewMode == 1 {
      this.BuildLookbookView();
      this.BuildFooterBar();
      return;
    };

    // Mode 2: Full EquipmentEx Slot Override Picker
    if this.m_viewMode == 2 {
      this.BuildSlotOverrideView();
      this.BuildFooterBar();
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

    this.AddBtn(r2, "SEARCH", 105.0, 40.0, 20, "search_go", 0, "", false);
    this.AddBtn(r2, "CLR", 65.0, 40.0, 20, "search_clr", 0, "", false);

    let brands = this.m_catalog.GetBrands();
    let curBrand = (this.m_brandIndex >= 0 && this.m_brandIndex < ArraySize(brands)) ? brands[this.m_brandIndex] : "ALL BRANDS";
    if StrLen(curBrand) > 18 {
      curBrand = StrLeft(curBrand, 17) + ".";
    };
    this.AddBtn(r2, "<", 42.0, 40.0, 22, "brand_prev", 0, "", false);
    this.AddBtn(r2, curBrand, 220.0, 40.0, 18, "brand_next", 0, "", this.m_brandIndex > 0);
    this.AddBtn(r2, ">", 42.0, 40.0, 22, "brand_next", 0, "", false);

    // Row 3: 7 Clean Categories + Favourites
    let r3 = this.MakeRow(6.0);
    let c = 0;
    while c <= 7 {
      this.AddBtn(r3, FHSlotHelper.GetCategoryName(c), 96.0, 34.0, 19, "cat", c, "", !this.m_favoritesOnly && this.m_category == c);
      c += 1;
    };
    this.AddBtn(r3, "FAV", 110.0, 34.0, 19, "fav_only", 0, "", this.m_favoritesOnly);

    // Paginated Clothing List with lazy-loaded 46x46 icons (8 items/page)
    let pageSize = 8;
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

      let dispName = item.displayName;
      if StrLen(dispName) > 48 {
        dispName = StrLeft(dispName, 47) + ".";
      };
      let subText = s"\(slotShort)  •  \(item.brand)";
      if StrLen(subText) > 58 {
        subText = StrLeft(subText, 57) + ".";
      };

      let iconRec = FHIconHelper.ResolveClothingIcon(item.recordID, isMale);
      let itemBtn = FHActionButton.MakeItemRow(
        row, dispName, subText, iconRec,
        745.0, 54.0,
        "equip", idx, item.idStr,
        this, n"OnFHButtonClick"
      );
      ArrayPush(this.m_buttons, itemBtn);

      this.AddBtn(row, "SLOT", 92.0, 54.0, 18, "slot_pick", idx, item.idStr, false);
      this.AddBtn(row, isFav ? "FAV" : "+", 62.0, 54.0, 18, "fav_toggle", idx, item.idStr, isFav);
      idx += 1;
    };

    // Pagination bar
    let pRow = this.MakeRow(12.0);
    this.AddBtn(pRow, "< PREV", 140.0, 36.0, 20, "page_prev", 0, "", false);
    let pText = new inkText();
    pText.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
    pText.SetFontSize(22);
    pText.SetTintColor(HDRColor(0.86, 0.82, 0.74, 1.0));
    pText.SetHorizontalAlignment(textHorizontalAlignment.Center);
    pText.SetVerticalAlignment(textVerticalAlignment.Center);
    pText.SetSize(610.0, 36.0);
    pText.SetText(s"PAGE \(this.m_page + 1) / \(totalPages)   (\(total) MATCHES)");
    pText.Reparent(pRow);
    this.AddBtn(pRow, "NEXT >", 140.0, 36.0, 20, "page_next", 0, "", false);

    // Currently Equipped strip
    let eqTitle = new inkText();
    eqTitle.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
    eqTitle.SetFontStyle(n"Semi-Bold");
    eqTitle.SetFontSize(19);
    eqTitle.SetTintColor(HDRColor(0.90, 0.76, 0.30, 1.0));
    eqTitle.SetText(s"EQUIPPED ON DRAFT (CLICK TO REMOVE):");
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
        this.AddBtn(eqRow, s"× \(shortS)", 180.0, 32.0, 17, "unequip", ei, ent.slotStr, true);
        shown += 1;
        ei += 1;
      };
    };

    // Draft -> Apply / Save Look / Cancel footer
    this.BuildFooterBar();
  }

  private func BuildFooterBar() -> Void {
    let fRow = this.MakeRow(10.0);
    this.AddBtn(fRow, s"APPLY TO WINDOW \(this.m_selectedMannequin + 1)", 420.0, 44.0, 22, "apply_window", 0, "", true);
    this.AddBtn(fRow, "SAVE LOOKBOOK", 240.0, 44.0, 20, "save_lb", 0, "", false);
    this.AddBtn(fRow, "CANCEL DRAFT", 240.0, 44.0, 20, "cancel", 0, "", false);
  }

  private func BuildLookbookView() -> Void {
    let topRow = this.MakeRow(10.0);
    this.AddBtn(topRow, "< BACK TO CATALOG", 260.0, 40.0, 21, "mode_cat", 0, "", false);
    this.AddBtn(topRow, s"+ SAVE CURRENT DRAFT AS LOOK", 360.0, 40.0, 21, "save_lb", 0, "", true);

    let lbs = this.m_sys.GetLookbooks();
    if ArraySize(lbs) == 0 {
      let empty = new inkText();
      empty.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
      empty.SetFontSize(24);
      empty.SetTintColor(HDRColor(0.75, 0.72, 0.65, 1.0));
      empty.SetText("No saved Lookbooks yet. Dress a model and click SAVE LOOKBOOK.");
      empty.Reparent(this.m_panel);
      return;
    };

    let i = 0;
    while i < ArraySize(lbs) && i < 12 {
      let lb = lbs[i];
      let rig = lb.isMale ? "MASC" : "FEM";
      let row = this.MakeRow(8.0);
      this.AddBtn(row, s"LOAD: \(lb.name)  [\(rig) | \(ArraySize(lb.entries)) pieces]", 760.0, 40.0, 21, "apply_lb", i, "", false);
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
    if Equals(tag, "apply_window") {
      this.m_sys.CommitPreviewSession();
      this.Close();
      return true;
    };
    if Equals(tag, "cancel") {
      this.m_sys.CancelPreviewSession();
      this.Close();
      return true;
    };
    if Equals(tag, "rot_l") {
      this.m_sys.RotatePreview(-45.0);
      return true;
    };
    if Equals(tag, "rot_r") {
      this.m_sys.RotatePreview(45.0);
      return true;
    };
    if Equals(tag, "rot_front") {
      this.m_sys.SetPreviewYaw(-90.0);
      return true;
    };
    if Equals(tag, "rot_side_l") {
      this.m_sys.SetPreviewYaw(-180.0);
      return true;
    };
    if Equals(tag, "rot_back") {
      this.m_sys.SetPreviewYaw(90.0);
      return true;
    };
    if Equals(tag, "rot_side_r") {
      this.m_sys.SetPreviewYaw(0.0);
      return true;
    };
    if Equals(tag, "mannequin") {
      if clicked.actionArg != this.m_selectedMannequin {
        this.m_selectedMannequin = clicked.actionArg;
        this.m_sys.BeginPreviewSession(this.m_selectedMannequin);
        this.RebuildUI();
      };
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
