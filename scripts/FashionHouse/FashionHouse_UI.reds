// Fashion House — Full-Screen 4K-Scaled Native Codeware InkUI Clothing Designer (3840x2160 virtual canvas)
// Left half (1700x2040): Open framed 3D model stage with header & mouse / key instructions
// Right half (1960x2040): Spacious neo-kitsch catalog with properly scaled clothing preview icons & Draft -> Apply/Cancel

module FashionHouse.UI
import Codeware.UI.*
import EquipmentEx.*
import FashionHouse.Catalog.*
import FashionHouse.Mannequins.*
import FashionHouse.Preview.*
import FashionHouse.Storage.*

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
      // Spawn separate Fitting Room preview dummy + free camera (leaves live window mannequins untouched)
      let prev = FHPreviewSystem.GetInstance(this.GetGameInstance());
      if IsDefined(prev) {
        prev.OpenPreview(mannequinIdx);
      };
      // Open full-screen Clothing Designer UI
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
    let fhSys = FashionHouseSystem.GetInstance(this.GetGameInstance());
    let idx = IsDefined(fhSys) ? fhSys.GetNearestPanelIndex() : 0;
    this.OpenForMannequin(idx);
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

public class FHPreviewHealthCallback extends DelayCallback {
  public let m_popup: wref<FashionHousePopup>;

  public static func Create(p: ref<FashionHousePopup>) -> ref<FHPreviewHealthCallback> {
    let cb = new FHPreviewHealthCallback();
    cb.m_popup = p;
    return cb;
  }

  public func Call() -> Void {
    if IsDefined(this.m_popup) {
      this.m_popup.CheckPreviewError();
    };
  }
}

public abstract class FHIconHelper {
  // Lazily resolves a single clothing item's UIIcon_Record (only called for the visible rows on the current page)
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

// Icons in one picture sheet all have different shapes (trousers are tall and narrow). This finds an icon's real shape
// and sizes the image to fit inside the square thumbnail without stretching.
public class FHIconFitter {
  private let m_img: wref<inkImage>;
  private let m_part: CName;
  private let m_atlas: ref<ResourceToken>;
  private let m_texture: ref<ResourceToken>;
  private let m_w: Float;
  private let m_h: Float;
  private let m_inPixels: Bool;

  public static func Create(img: ref<inkImage>, atlasPath: ResRef, part: CName) -> ref<FHIconFitter> {
    let self = new FHIconFitter();
    self.m_img = img;
    img.SetVisible(false); // shown by Show(), once it has its real shape
    self.m_part = part;
    self.m_atlas = GameInstance.GetResourceDepot().LoadResource(atlasPath);
    return self;
  }

  private func FindPart(parts: array<inkTextureAtlasMapper>) -> Bool {
    for p in parts {
      if Equals(p.partName, this.m_part) {
        this.m_w = Cast<Float>(p.clippingRectInPixels.right - p.clippingRectInPixels.left);
        this.m_h = Cast<Float>(p.clippingRectInPixels.bottom - p.clippingRectInPixels.top);
        this.m_inPixels = this.m_w > 0.0 && this.m_h > 0.0;
        if !this.m_inPixels {
          this.m_w = p.clippingRectInUVCoords.Right - p.clippingRectInUVCoords.Left;
          this.m_h = p.clippingRectInUVCoords.Bottom - p.clippingRectInUVCoords.Top;
        };
        return this.m_w > 0.0 && this.m_h > 0.0;
      };
    };
    return false;
  }

  public func Show() -> Void {
    if IsDefined(this.m_img) {
      this.m_img.SetVisible(true);
    };
  }

  // Returns true when finished (fitted, or nothing more can be done); false while still loading
  public func Step() -> Bool {
    if !IsDefined(this.m_img) || !IsDefined(this.m_atlas) || this.m_atlas.IsFailed() {
      return true;
    };
    if this.m_w <= 0.0 {
      if !this.m_atlas.IsLoaded() {
        return false;
      };
      let atlas = this.m_atlas.GetResource() as inkTextureAtlas;
      if !IsDefined(atlas) {
        return true;
      };
      let slot = atlas.slots[0];
      let texRef = slot.texture;
      if !this.FindPart(slot.parts) {
        if !this.FindPart(atlas.parts) {
          this.m_atlas = null;
          return true;
        };
        texRef = atlas.texture;
      };
      if !this.m_inPixels && !ResourceAsyncRef.IsEmpty(texRef) {
        this.m_texture = GameInstance.GetResourceDepot().LoadResource(ResourceAsyncRef.GetPath(texRef));
      };
    };
    let w = this.m_w;
    let h = this.m_h;
    if !this.m_inPixels && IsDefined(this.m_texture) && !this.m_texture.IsFailed() {
      if !this.m_texture.IsLoaded() {
        return false;
      };
      // The icon's place is a fraction of the sheet, so the sheet's own shape counts too. Unknown size: assume square
      let tex = this.m_texture.GetResource() as CBitmapTexture;
      if IsDefined(tex) && tex.width > 0u && tex.height > 0u {
        w *= Cast<Float>(tex.width);
        h *= Cast<Float>(tex.height);
      };
    };
    let k = 92.0 / MaxF(w, h);
    w *= k;
    h *= k;
    this.m_img.SetSize(w, h);
    this.m_img.SetMargin(inkMargin(3.0 + (92.0 - w) * 0.5, 3.0 + (92.0 - h) * 0.5, 0.0, 0.0));
    return true;
  }
}

public class FHIconFitTick extends DelayCallback {
  public let m_popup: wref<FashionHousePopup>;
  public let m_token: Int32;
  public let m_tries: Int32;

  public static func Create(p: ref<FashionHousePopup>, token: Int32, tries: Int32) -> ref<FHIconFitTick> {
    let cb = new FHIconFitTick();
    cb.m_popup = p;
    cb.m_token = token;
    cb.m_tries = tries;
    return cb;
  }

  public func Call() -> Void {
    if IsDefined(this.m_popup) {
      this.m_popup.FitIcons(this.m_token, this.m_tries);
    };
  }
}

public class FHActionButton {
  public let iconFitter: ref<FHIconFitter>;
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
      bg.SetOpacity(0.32);
    } else {
      bg.SetTintColor(HDRColor(0.08, 0.07, 0.10, 1.0)); // Deep Obsidian
      bg.SetOpacity(0.92);
    };
    bg.Reparent(root);

    let border = new FHBorder();
    border.SetAnchor(inkEAnchor.Fill);
    border.SetThickness(active ? 3.0 : 1.5);
    if active {
      border.SetTintColor(HDRColor(0.94, 0.80, 0.34, 1.0));
    } else {
      border.SetTintColor(HDRColor(0.45, 0.38, 0.22, 1.0));
    };
    border.SetOpacity(active ? 0.95 : 0.60);
    border.Reparent(root);

    let lbl = new inkText();
    lbl.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
    lbl.SetFontStyle(active ? n"Semi-Bold" : n"Medium");
    lbl.SetFontSize(fontSize);
    lbl.SetTintColor(active ? HDRColor(0.99, 0.96, 0.86, 1.0) : HDRColor(0.88, 0.84, 0.76, 1.0));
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

  // Spacious 4K catalog row with a properly scaled, non-overflowing 120x96 clothing preview icon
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
    bg.SetOpacity(0.93);
    bg.Reparent(root);

    let border = new FHBorder();
    border.SetAnchor(inkEAnchor.Fill);
    border.SetThickness(1.5);
    border.SetTintColor(HDRColor(0.45, 0.38, 0.22, 1.0));
    border.SetOpacity(0.60);
    border.Reparent(root);

    // Left 98x98 square 1:1 preview thumbnail box (matches Cyberpunk's square clothing icons)
    let thumbBox = new inkCanvas();
    thumbBox.SetSize(98.0, 98.0);
    thumbBox.SetMargin(inkMargin(10.0, 8.0, 0.0, 0.0));
    thumbBox.Reparent(root);

    let thumbBg = new inkRectangle();
    thumbBg.SetAnchor(inkEAnchor.Fill);
    thumbBg.SetTintColor(HDRColor(0.04, 0.03, 0.05, 1.0));
    thumbBg.SetOpacity(0.96);
    thumbBg.Reparent(thumbBox);

    let thumbBorder = new FHBorder();
    thumbBorder.SetAnchor(inkEAnchor.Fill);
    thumbBorder.SetThickness(1.5);
    thumbBorder.SetTintColor(HDRColor(0.68, 0.56, 0.25, 1.0));
    thumbBorder.SetOpacity(0.65);
    thumbBorder.Reparent(thumbBox);

    if IsDefined(iconRec) {
      let img = new inkImage();
      img.SetSize(92.0, 92.0);
      img.SetMargin(inkMargin(3.0, 3.0, 0.0, 0.0));
      img.SetFitToContent(false);
      img.SetContentHAlign(inkEHorizontalAlign.Fill);
      img.SetContentVAlign(inkEVerticalAlign.Fill);
      img.SetAtlasResource(iconRec.AtlasResourcePath());
      img.SetTexturePart(iconRec.AtlasPartName());
      img.Reparent(thumbBox);
      b.iconFitter = FHIconFitter.Create(img, iconRec.AtlasResourcePath(), iconRec.AtlasPartName());
    } else {
      let fallback = new inkText();
      fallback.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
      fallback.SetFontStyle(n"Bold");
      fallback.SetFontSize(34);
      fallback.SetTintColor(HDRColor(0.68, 0.56, 0.25, 1.0));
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
    lbl.SetFontSize(36);
    lbl.SetTintColor(HDRColor(0.96, 0.93, 0.86, 1.0));
    lbl.SetMargin(inkMargin(126.0, 14.0, 16.0, 0.0));
    lbl.SetSize(w - 142.0, 44.0);
    lbl.SetText(titleText);
    lbl.Reparent(root);

    // Slot + Brand subtitle (bottom line)
    let sub = new inkText();
    sub.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
    sub.SetFontStyle(n"Medium");
    sub.SetFontSize(26);
    sub.SetTintColor(HDRColor(0.80, 0.68, 0.34, 1.0));
    sub.SetMargin(inkMargin(126.0, 62.0, 16.0, 0.0));
    sub.SetSize(w - 142.0, 34.0);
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

public class FHPreviewKeyTick extends DelayCallback {
  public let m_popup: wref<FashionHousePopup>;

  public static func Create(popup: ref<FashionHousePopup>) -> ref<FHPreviewKeyTick> {
    let cb = new FHPreviewKeyTick();
    cb.m_popup = popup;
    return cb;
  }

  public func Call() -> Void {
    if IsDefined(this.m_popup) {
      this.m_popup.TickPreviewKeys();
    };
  }
}

public class FHApplyWaitTick extends DelayCallback {
  public let m_popup: wref<FashionHousePopup>;

  public static func Create(popup: ref<FashionHousePopup>) -> ref<FHApplyWaitTick> {
    let cb = new FHApplyWaitTick();
    cb.m_popup = popup;
    return cb;
  }

  public func Call() -> Void {
    if IsDefined(this.m_popup) {
      this.m_popup.WaitForWindow();
    };
  }
}

public class FashionHousePopup extends InGamePopup {
  private let m_applying: Bool;       // Apply was clicked: waiting for the window model to stand in its pose
  private let m_applyTicks: Int32;
  private let m_applyShown: Float;    // progress as drawn, follows the real one smoothly
  private let m_busyBox: wref<inkCanvas>;
  private let m_busyText: wref<inkText>;
  private let m_busyPercent: wref<inkText>;
  private let m_busyFill: wref<inkRectangle>;
  private let m_busyGlint: wref<inkRectangle>;
  private let m_sys: ref<FashionHouseSystem>;
  private let m_prev: ref<FHPreviewSystem>;
  private let m_fitToken: Int32;
  private let m_catalog: ref<FHCatalog>;
  private let m_panel: wref<inkVerticalPanel>;
  private let m_stageHeader: wref<inkVerticalPanel>;
  private let m_searchInput: ref<HubTextInput>;

  // Mouse and arrow keys on the preview
  private let m_overStage: Bool;      // the pointer is over the model's half of the screen
  private let m_dragging: Bool;       // left button: turn
  private let m_moving: Bool;         // middle button: move
  private let m_dragLogged: Bool;
  private let m_wheelAxis: Bool;      // the wheel reports as movement, so ignore it as a key
  private let m_keyTurn: Float;       // -1, 0 or 1 while an arrow key is held
  private let m_keyLift: Float;
  private let m_keyTicking: Bool;
  private let m_inputOn: Bool;
  private let m_buttons: array<ref<FHActionButton>>;

  // UI State
  private let m_selectedMannequin: Int32;
  private let m_category: Int32;
  private let m_brandIndex: Int32;
  private let m_tagIndex: Int32;
  private let m_choicePage: Int32; // page of the brand or tag picker
  private let m_favoritesOnly: Bool;
  private let m_searchQuery: String;
  private let m_page: Int32;
  private let m_viewMode: Int32; // 0 = Catalog, 1 = Lookbooks, 2 = Slot Override, 3 = Tag picker, 4 = Pose picker, 5 = Brand picker
  private let m_slotsExpanded: Bool;
  private let m_overrideAllSlots: Bool;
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

  public func UseCursor() -> Bool {
    return true;
  }

  // Keep world unblurred, un-blacked-out, and live so the framed preview model shines through the left stage
  protected func SetBackgroundBlur() -> Void {}
  protected func ResetBackgroundBlur() -> Void {}
  protected func SetTimeDilation() -> Void {}
  protected func ResetTimeDilation() -> Void {}

  protected func SetUIContext() -> Void {
    let uiSystem: ref<UISystem> = GameInstance.GetUISystem(this.GetGame());
    uiSystem.PushGameContext(UIGameContext.ModalPopup);
  }

  protected func ResetUIContext() -> Void {
    let uiSystem: ref<UISystem> = GameInstance.GetUISystem(this.GetGame());
    uiSystem.PopGameContext(UIGameContext.ModalPopup);
  }

  protected func CreateVignette() -> Void {}

  // Cyberpunk 2077 InkUI virtual resolution is 3840 x 2160
  protected func CreateContainer() -> Void {
    let root = this.GetRootCompoundWidget();

    // ---- LEFT HALF: Open Framed 3D Model Stage (1660 x 1984, 88px safe margin for 3D visor curve) ----
    let stageFrame = new inkCanvas();
    stageFrame.SetName(n"fh_stage_frame");
    stageFrame.SetAnchor(inkEAnchor.TopLeft);
    stageFrame.SetAnchorPoint(Vector2(0.0, 0.0));
    stageFrame.SetMargin(inkMargin(88.0, 88.0, 0.0, 0.0));
    stageFrame.SetSize(Vector2(1660.0, 1984.0));
    stageFrame.Reparent(root);

    let stageBorder = new FHBorder();
    stageBorder.SetAnchor(inkEAnchor.Fill);
    stageBorder.SetThickness(3.0);
    stageBorder.SetTintColor(HDRColor(0.83, 0.69, 0.22, 1.0));
    stageBorder.SetOpacity(0.70);
    stageBorder.Reparent(stageFrame);

    // Top bar inside Left Stage (status caption)
    let hdrBar = new inkCanvas();
    hdrBar.SetAnchor(inkEAnchor.TopLeft);
    hdrBar.SetSize(Vector2(1660.0, 114.0));
    hdrBar.Reparent(stageFrame);

    let hdrBg = new inkRectangle();
    hdrBg.SetAnchor(inkEAnchor.Fill);
    hdrBg.SetTintColor(HDRColor(0.05, 0.04, 0.06, 1.0));
    hdrBg.SetOpacity(0.86);
    hdrBg.Reparent(hdrBar);

    let hdrPanel = new inkVerticalPanel();
    hdrPanel.SetAnchor(inkEAnchor.Fill);
    hdrPanel.SetMargin(inkMargin(28.0, 18.0, 28.0, 14.0));
    hdrPanel.Reparent(hdrBar);
    this.m_stageHeader = hdrPanel;

    // Invisible area over the model: tells us that the mouse is meant for the preview
    let dragArea = new inkCanvas();
    dragArea.SetName(n"fh_drag_area");
    dragArea.SetAnchor(inkEAnchor.TopLeft);
    dragArea.SetMargin(inkMargin(0.0, 114.0, 0.0, 0.0));
    dragArea.SetSize(Vector2(1660.0, 1800.0));
    dragArea.SetInteractive(true);
    dragArea.Reparent(stageFrame);
    let dragBg = new inkRectangle();
    dragBg.SetAnchor(inkEAnchor.Fill);
    dragBg.SetTintColor(HDRColor(0.0, 0.0, 0.0, 1.0));
    dragBg.SetOpacity(0.005);
    dragBg.Reparent(dragArea);
    dragArea.RegisterToCallback(n"OnHoverOver", this, n"OnStageHoverOver");
    dragArea.RegisterToCallback(n"OnHoverOut", this, n"OnStageHoverOut");

    // Instructions in a slim bar at the bottom (the buttons that were here are gone: user, 30 Dec)
    let hintBar = new inkCanvas();
    hintBar.SetAnchor(inkEAnchor.BottomLeft);
    hintBar.SetAnchorPoint(Vector2(0.0, 1.0));
    hintBar.SetSize(Vector2(1660.0, 70.0));
    hintBar.Reparent(stageFrame);

    let hintBg = new inkRectangle();
    hintBg.SetAnchor(inkEAnchor.Fill);
    hintBg.SetTintColor(HDRColor(0.05, 0.04, 0.06, 1.0));
    hintBg.SetOpacity(0.88);
    hintBg.Reparent(hintBar);

    let hint = new inkText();
    hint.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
    hint.SetFontStyle(n"Medium");
    hint.SetFontSize(30);
    hint.SetTintColor(HDRColor(0.95, 0.88, 0.70, 1.0));
    hint.SetAnchor(inkEAnchor.Centered);
    hint.SetAnchorPoint(Vector2(0.5, 0.5));
    hint.SetText("LEFT DRAG: TURN    MIDDLE DRAG: MOVE    WHEEL: ZOOM    ARROW KEYS: TURN, UP / DOWN    R: RESET    RIGHT CLICK: CLOSE");
    hint.Reparent(hintBar);

    // ---- RIGHT HALF: Full-Height Neo-Kitsch Catalog Panel (1940 x 1984) ----
    let container = new inkCanvas();
    container.SetName(n"fh_container");
    container.SetAnchor(inkEAnchor.TopRight);
    container.SetAnchorPoint(Vector2(1.0, 0.0));
    container.SetMargin(inkMargin(0.0, 88.0, 88.0, 0.0));
    container.SetSize(Vector2(1940.0, 1984.0));
    container.Reparent(root);
    this.m_container = container;
    this.SetContainerWidget(container);
  }

  protected cb func OnCreate() -> Void {
    super.OnCreate();

    let bg = new inkRectangle();
    bg.SetAnchor(inkEAnchor.Fill);
    bg.SetTintColor(HDRColor(0.05, 0.04, 0.06, 1.0));
    bg.SetOpacity(0.94);
    bg.Reparent(this.m_container);

    let frame = new FHBorder();
    frame.SetAnchor(inkEAnchor.Fill);
    frame.SetThickness(3.5);
    frame.SetTintColor(HDRColor(0.83, 0.69, 0.22, 1.0));
    frame.SetOpacity(0.90);
    frame.Reparent(this.m_container);

    let panel = new inkVerticalPanel();
    panel.SetAnchor(inkEAnchor.Fill);
    panel.SetMargin(inkMargin(36.0, 30.0, 36.0, 28.0));
    panel.SetChildMargin(inkMargin(0.0, 0.0, 0.0, 14.0));
    panel.Reparent(this.m_container);
    this.m_panel = panel;
  }

  protected cb func OnShow() -> Void {
    super.OnShow();
    let gi = this.GetGame();
    this.m_sys = FashionHouseSystem.GetInstance(gi);
    this.m_prev = FHPreviewSystem.GetInstance(gi);
    this.m_catalog = this.m_sys.GetCatalog();
    if this.m_initialMannequin >= 0 && this.m_initialMannequin < 4 {
      this.m_selectedMannequin = this.m_initialMannequin;
    } else {
      this.m_selectedMannequin = this.m_sys.GetNearestPanelIndex();
    };
    this.m_category = 0;
    this.m_brandIndex = 0;
    this.m_tagIndex = 0;
    this.m_favoritesOnly = false;
    this.m_searchQuery = "";
    this.m_page = 0;
    this.m_viewMode = 0;
    this.m_slotsExpanded = false;
    this.m_overrideAllSlots = false;

    this.RefreshFiltered();
    this.RebuildUI();
    this.StartPreviewInput();

    // Re-check once after the 3.0s spawn timeout so any silent camera/dummy load failure is shown immediately
    GameInstance.GetDelaySystem(gi).DelayCallback(FHPreviewHealthCallback.Create(this), 3.3);
  }

  // Gives every icon on the page its real shape; tries again every 0.1 s (up to 5 s) for sheets that are still loading
  public func FitIcons(token: Int32, tries: Int32) -> Void {
    if token != this.m_fitToken {
      return;
    };
    let waiting = false;
    for b in this.m_buttons {
      if IsDefined(b.iconFitter) {
        // After 5 s show it as it is rather than leave the frame empty
        if b.iconFitter.Step() || tries >= 50 {
          b.iconFitter.Show();
          b.iconFitter = null;
        } else {
          waiting = true;
        };
      };
    };
    if waiting && tries < 50 {
      GameInstance.GetDelaySystem(this.GetGame()).DelayCallback(FHIconFitTick.Create(this, token, tries + 1), 0.1, false);
    };
  }

  public func CheckPreviewError() -> Void {
    if IsDefined(this.m_prev) && NotEquals(this.m_prev.GetErrorMessage(), "") {
      this.RebuildUI();
    };
  }

  // ---- Mouse and arrow keys on the preview ----
  // Read straight from the device (Codeware), because this menu does not get the game's own mouse actions

  private func StartPreviewInput() -> Void {
    if !this.m_inputOn {
      this.m_inputOn = true;
      GameInstance.GetCallbackSystem().RegisterCallback(n"Input/Key", this, n"OnPreviewKey", true);
      GameInstance.GetCallbackSystem().RegisterCallback(n"Input/Axis", this, n"OnPreviewAxis", true);
    };
  }

  private func StopPreviewInput() -> Void {
    this.m_dragging = false;
    this.m_moving = false;
    this.m_keyTurn = 0.0;
    this.m_keyLift = 0.0;
    if this.m_inputOn {
      this.m_inputOn = false;
      GameInstance.GetCallbackSystem().UnregisterCallback(n"Input/Key", this, n"OnPreviewKey");
      GameInstance.GetCallbackSystem().UnregisterCallback(n"Input/Axis", this, n"OnPreviewAxis");
    };
  }

  protected cb func OnStageHoverOver(evt: ref<inkPointerEvent>) -> Bool {
    this.m_overStage = true;
  }

  protected cb func OnStageHoverOut(evt: ref<inkPointerEvent>) -> Bool {
    this.m_overStage = false;
  }

  protected cb func OnPreviewKey(evt: ref<KeyInputEvent>) -> Void {
    if !this.m_inputOn || !IsDefined(this.m_prev) {
      return;
    };
    let key = evt.GetKey();
    let down = Equals(evt.GetAction(), EInputAction.IACT_Press);
    let up = Equals(evt.GetAction(), EInputAction.IACT_Release);
    if !down && !up {
      return;
    };

    if Equals(key, EInputKey.IK_LeftMouse) {
      this.m_dragging = down && this.m_overStage;
      return;
    };
    // Not the right button: the game uses it as "back", which closes this window
    if Equals(key, EInputKey.IK_MiddleMouse) {
      this.m_moving = down && this.m_overStage;
      return;
    };
    if Equals(key, EInputKey.IK_MouseWheelUp) || Equals(key, EInputKey.IK_MouseWheelDown) {
      if down && this.m_overStage && !this.m_wheelAxis {
        this.m_prev.ZoomPreview(Equals(key, EInputKey.IK_MouseWheelUp) ? 3.0 : -3.0);
      };
      return;
    };

    // While typing in the search box these keys belong to the text
    let typing = this.m_viewMode == 0 && IsDefined(this.m_searchInput) && this.m_searchInput.IsFocused();
    if Equals(key, EInputKey.IK_R) {
      if down && !typing {
        this.m_prev.ResetPreviewView();
      };
      return;
    };
    let amount = (down && !typing) ? 1.0 : 0.0;
    if Equals(key, EInputKey.IK_Left) {
      this.m_keyTurn = -amount;
    } else if Equals(key, EInputKey.IK_Right) {
      this.m_keyTurn = amount;
    } else if Equals(key, EInputKey.IK_Up) {
      this.m_keyLift = amount;
    } else if Equals(key, EInputKey.IK_Down) {
      this.m_keyLift = -amount;
    } else {
      return;
    };
    if !this.m_keyTicking && (this.m_keyTurn != 0.0 || this.m_keyLift != 0.0) {
      this.m_keyTicking = true;
      this.TickPreviewKeys();
    };
  }

  // Runs 50 times a second while an arrow key is held
  public func TickPreviewKeys() -> Void {
    if !this.m_inputOn || !IsDefined(this.m_prev) || (this.m_keyTurn == 0.0 && this.m_keyLift == 0.0) {
      this.m_keyTicking = false;
      return;
    };
    if this.m_keyTurn != 0.0 {
      this.m_prev.RotatePreview(this.m_keyTurn * 2.0);
    };
    if this.m_keyLift != 0.0 {
      this.m_prev.LiftPreview(this.m_keyLift * 0.014);
    };
    GameInstance.GetDelaySystem(this.GetGame()).DelayCallback(FHPreviewKeyTick.Create(this), 0.02, false);
  }

  protected cb func OnPreviewAxis(evt: ref<AxisInputEvent>) -> Void {
    if !this.m_inputOn || !IsDefined(this.m_prev) {
      return;
    };
    let key = evt.GetKey();
    let value = evt.GetValue();
    if value == 0.0 {
      return;
    };
    if Equals(key, EInputKey.IK_MouseZ) {
      this.m_wheelAxis = true;
      if this.m_overStage {
        this.m_prev.ZoomPreview(value > 0.0 ? 3.0 : -3.0);
      };
      return;
    };
    if this.m_moving {
      if Equals(key, EInputKey.IK_MouseX) {
        this.m_prev.MovePreview(value, 0.0);
      } else if Equals(key, EInputKey.IK_MouseY) {
        this.m_prev.MovePreview(0.0, value);
      };
      return;
    };
    if !this.m_dragging {
      return;
    };
    if Equals(key, EInputKey.IK_MouseX) {
      if !this.m_dragLogged {
        this.m_dragLogged = true;
        FTLog(s"[FashionHouse] Preview drag: first movement \(value)");
      };
      // The side facing you follows the mouse
      this.m_prev.RotatePreview(ClampF(value * 0.35, -45.0, 45.0));
    };
  }

  // Closes the menu as soon as the window model is dressed and in its pose, so its changes are never seen.
  // The outfit is saved already, so ESC can still close it earlier. Gives up waiting after 45 s (900 checks of 0.05 s)
  public func WaitForWindow() -> Void {
    if !this.m_applying {
      return;
    };
    this.m_applyTicks += 1;
    let ready = this.m_sys.IsWindowReady(this.m_prev.GetTargetWindow());
    if ready || this.m_applyTicks > 900 {
      FTLog(s"[FashionHouse] Apply: window model ready=\(ready) after \(this.m_applyTicks) checks");
      this.m_applying = false;
      this.m_prev.ClosePreview();
      this.Close();
      return;
    };
    this.TickBusyPanel();
    GameInstance.GetDelaySystem(this.GetGame()).DelayCallback(FHApplyWaitTick.Create(this), 0.05, false);
  }

  private func MakeBusyText(parent: ref<inkCompoundWidget>, text: String, size: Int32, top: Float, color: HDRColor) -> ref<inkText> {
    let t = new inkText();
    t.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
    t.SetFontStyle(n"Bold");
    t.SetFontSize(size);
    t.SetTintColor(color);
    t.SetAnchor(inkEAnchor.TopCenter);
    t.SetAnchorPoint(Vector2(0.5, 0.0));
    t.SetMargin(inkMargin(0.0, top, 0.0, 0.0));
    t.SetText(text);
    t.Reparent(parent);
    return t;
  }

  // Big panel in the middle of the screen while the window model is dressed (up to about 11 s seen), so it never looks like a hang
  private func ShowBusyPanel() -> Void {
    let gold = HDRColor(0.92, 0.78, 0.30, 1.0);
    let pale = HDRColor(0.95, 0.88, 0.70, 1.0);
    let box = new inkCanvas();
    box.SetName(n"fh_busy");
    box.SetAnchor(inkEAnchor.Centered);
    box.SetAnchorPoint(Vector2(0.5, 0.5));
    box.SetSize(Vector2(1500.0, 440.0));
    box.Reparent(this.GetRootCompoundWidget());
    let bg = new inkRectangle();
    bg.SetAnchor(inkEAnchor.Fill);
    bg.SetTintColor(HDRColor(0.05, 0.04, 0.06, 1.0));
    bg.SetOpacity(0.97);
    bg.Reparent(box);
    let frame = new FHBorder();
    frame.SetAnchor(inkEAnchor.Fill);
    frame.SetThickness(4.0);
    frame.SetTintColor(HDRColor(0.83, 0.69, 0.22, 1.0));
    frame.Reparent(box);

    this.MakeBusyText(box, s"DRESSING WINDOW \(this.m_selectedMannequin + 1)", 68, 44.0, gold);
    this.m_busyText = this.MakeBusyText(box, "Getting the model ready", 40, 140.0, pale);
    this.m_busyPercent = this.MakeBusyText(box, "0%", 40, 292.0, gold);
    this.MakeBusyText(box, "Your outfit is saved. This closes by itself when the model is ready", 32, 362.0, pale);

    // The bar: 1300 wide
    let bar = new inkCanvas();
    bar.SetAnchor(inkEAnchor.TopLeft);
    bar.SetMargin(inkMargin(100.0, 226.0, 0.0, 0.0));
    bar.SetSize(Vector2(1300.0, 44.0));
    bar.Reparent(box);
    let back = new inkRectangle();
    back.SetAnchor(inkEAnchor.Fill);
    back.SetTintColor(HDRColor(0.20, 0.17, 0.12, 1.0));
    back.Reparent(bar);
    let fill = new inkRectangle();
    fill.SetAnchor(inkEAnchor.TopLeft);
    fill.SetSize(Vector2(1.0, 44.0));
    fill.SetTintColor(HDRColor(0.83, 0.69, 0.22, 1.0));
    fill.Reparent(bar);
    let glint = new inkRectangle();
    glint.SetAnchor(inkEAnchor.TopLeft);
    glint.SetSize(Vector2(90.0, 44.0));
    glint.SetTintColor(HDRColor(1.0, 0.95, 0.75, 1.0));
    glint.SetOpacity(0.35);
    glint.Reparent(bar);
    this.m_busyBox = box;
    this.m_busyFill = fill;
    this.m_busyGlint = glint;
    this.m_applyShown = 0.0;
  }

  private func TickBusyPanel() -> Void {
    if !IsDefined(this.m_busyBox) {
      return;
    };
    let text: String;
    let real = this.m_sys.GetApplyProgress(this.m_prev.GetTargetWindow(), text);
    if real > this.m_applyShown {
      this.m_applyShown += (real - this.m_applyShown) * 0.15;
    } else if this.m_applyShown < 0.98 {
      this.m_applyShown += 0.0003;
    };
    this.m_busyText.SetText(text);
    this.m_busyPercent.SetText(s"\(RoundF(this.m_applyShown * 100.0))%");
    this.m_busyFill.SetSize(Vector2(MaxF(1.0, 1300.0 * this.m_applyShown), 44.0));
    // A light that runs along the whole bar in 1.5 s, so something moves even while one garment takes long
    this.m_busyGlint.SetMargin(inkMargin(Cast<Float>(this.m_applyTicks % 30) / 29.0 * 1210.0, 0.0, 0.0, 0.0));
  }

  protected cb func OnHide() -> Void {
    this.m_applying = false;
    this.StopPreviewInput();
    if IsDefined(this.m_prev) && this.m_prev.IsActive() {
      this.m_prev.ClosePreview();
    };
    super.OnHide();
    let menuSys = FashionHouseMenuSystem.GetInstance(this.GetGame());
    if IsDefined(menuSys) {
      menuSys.ClearActivePopup();
    };
  }

  // Override InGamePopup's IsTopPopup() gate so ESC / cancel ALWAYS closes both the Designer UI and preview
  protected cb func OnGlobalReleaseInput(evt: ref<inkPointerEvent>) -> Bool {
    if (evt.IsAction(n"cancel") || evt.IsAction(n"UI_Cancel") || evt.IsAction(n"back")) && !evt.IsHandled() {
      if IsDefined(this.m_prev) {
        this.m_prev.ClosePreview();
      };
      this.Close();
      evt.Handle();
      return true;
    };
    return super.OnGlobalReleaseInput(evt);
  }

  private func GetPageSize() -> Int32 {
    return this.m_slotsExpanded ? 6 : 8;
  }

  private func RefreshFiltered() -> Void {
    let brands = this.m_catalog.GetBrands();
    let brand = "ALL BRANDS";
    if this.m_brandIndex >= 0 && this.m_brandIndex < ArraySize(brands) {
      brand = brands[this.m_brandIndex];
    };
    let tagNames = this.m_catalog.GetTags();
    let tagFilter = "ALL TAGS";
    if this.m_tagIndex >= 0 && this.m_tagIndex < ArraySize(tagNames) {
      tagFilter = tagNames[this.m_tagIndex];
    };
    this.m_filtered = this.m_catalog.Filter(this.m_category, brand, tagFilter, this.m_searchQuery, this.m_favoritesOnly);
    let pageSize = this.GetPageSize();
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

  private func BuildStageOverlays() -> Void {
    let isMale = IsDefined(this.m_prev) && this.m_prev.GetDraftIsMale();
    let genderLabel = isMale ? "MASC" : "FEM";
    let finishLabel = IsDefined(this.m_prev) ? FashionHouseSystem.GetFinishName(this.m_prev.GetDraftFinishIndex()) : "WHITE";
    let poseLabel = IsDefined(this.m_prev) ? FHPosePlayer.GetName(this.m_prev.GetDraftStanceIndex()) : "NATURAL";
    let draftEntries: array<ref<FHSlotEntry>>;
    if IsDefined(this.m_prev) {
      draftEntries = this.m_prev.GetDraftEntries();
    };
    let pieceCount = ArraySize(draftEntries);

    if IsDefined(this.m_stageHeader) {
      this.m_stageHeader.RemoveAllChildren();
      let errMsg = IsDefined(this.m_prev) ? this.m_prev.GetErrorMessage() : "";
      let h1 = new inkText();
      h1.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
      h1.SetFontStyle(n"Bold");
      h1.SetFontSize(42);
      if NotEquals(errMsg, "") {
        h1.SetTintColor(HDRColor(0.95, 0.30, 0.25, 1.0));
        h1.SetText("PREVIEW FAILED TO LOAD");
      } else if this.m_applying {
        h1.SetTintColor(HDRColor(0.92, 0.78, 0.30, 1.0));
        h1.SetText(s"DRESSING WINDOW \(this.m_selectedMannequin + 1)...");
      } else {
        h1.SetTintColor(HDRColor(0.92, 0.78, 0.30, 1.0));
        h1.SetText(s"STUDIO PREVIEW  •  TARGET: WINDOW \(this.m_selectedMannequin + 1)");
      };
      h1.Reparent(this.m_stageHeader);

      let h2 = new inkText();
      h2.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
      h2.SetFontStyle(n"Medium");
      h2.SetFontSize(28);
      if NotEquals(errMsg, "") {
        h2.SetTintColor(HDRColor(0.98, 0.72, 0.68, 1.0));
        h2.SetText(s"\(errMsg)  —  Press CANCEL or ESC to close");
      } else if this.m_applying {
        h2.SetTintColor(HDRColor(0.84, 0.80, 0.72, 1.0));
        h2.SetText("This closes by itself when the model is in its pose");
      } else {
        h2.SetTintColor(HDRColor(0.84, 0.80, 0.72, 1.0));
        h2.SetText(s"TARGET RIG: \(genderLabel)   |   FINISH: \(finishLabel)   |   POSE: \(poseLabel)   |   \(pieceCount) EQUIPPED");
        for ent in draftEntries {
          if FHGuard.Get().IsSkipped(ent.itemStr) {
            h2.SetTintColor(HDRColor(0.98, 0.72, 0.40, 1.0));
            h2.SetText(s"LEFT OFF AFTER A CRASH: \(FHGuard.Get().GetName(ent.itemStr))   |   PICK IT AGAIN TO RETRY");
          };
        };
      };
      h2.Reparent(this.m_stageHeader);
    };
  }

  private func RebuildUI() -> Void {
    this.m_panel.RemoveAllChildren();
    ArrayClear(this.m_buttons);

    let isMale = IsDefined(this.m_prev) && this.m_prev.GetDraftIsMale();
    let genderLabel = isMale ? "MASC" : "FEM";
    let finishLabel = IsDefined(this.m_prev) ? FashionHouseSystem.GetFinishName(this.m_prev.GetDraftFinishIndex()) : "WHITE";
    let poseLabel = IsDefined(this.m_prev) ? FHPosePlayer.GetName(this.m_prev.GetDraftStanceIndex()) : "NATURAL";

    this.BuildStageOverlays();

    // Header (inner width = 1868 px) — wrap title in fixed-width canvas so CANCEL aligns cleanly to the right
    let hdr = this.MakeRow(16.0);
    let titleWrap = new inkCanvas();
    titleWrap.SetSize(1612.0, 68.0);
    titleWrap.Reparent(hdr);

    let title = new inkText();
    title.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
    title.SetFontStyle(n"Bold");
    title.SetFontSize(50);
    title.SetTintColor(HDRColor(0.92, 0.78, 0.30, 1.0));
    title.SetText(s"FASHION HOUSE  |  CLOTHING DESIGNER  (\(this.m_catalog.GetTotalCount()))");
    title.SetAnchor(inkEAnchor.CenterLeft);
    title.SetAnchorPoint(Vector2(0.0, 0.5));
    title.Reparent(titleWrap);

    this.AddBtn(hdr, "CANCEL", 240.0, 66.0, 34, "cancel", 0, "", false);

    // Row 1: Rig / Finish / Display Pose / Strip / Lookbooks (1 console = 1 mannequin; no P1-P4 tabs)
    let r1 = this.MakeRow(12.0);
    this.AddBtn(r1, s"RIG: \(genderLabel)", 340.0, 72.0, 32, "gender", 0, "", false);
    this.AddBtn(r1, s"MAT: \(finishLabel)", 390.0, 72.0, 32, "finish", 0, "", false);
    this.AddBtn(r1, s"POSE: \(poseLabel)", 410.0, 72.0, 30, "pose", 0, "", this.m_viewMode == 4);
    this.AddBtn(r1, "STRIP ALL", 320.0, 72.0, 32, "strip", 0, "", false);
    this.AddBtn(r1, "LOOKBOOKS", 360.0, 72.0, 32, "mode_lb", 0, "", this.m_viewMode == 1);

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

    // Mode 3: All tags at once
    if this.m_viewMode == 3 {
      this.BuildChoiceView(false);
      this.BuildFooterBar();
      return;
    };

    // Mode 4: Poses
    if this.m_viewMode == 4 {
      this.BuildPoseView();
      this.BuildFooterBar();
      return;
    };

    // Mode 5: All brands at once
    if this.m_viewMode == 5 {
      this.BuildChoiceView(true);
      this.BuildFooterBar();
      return;
    };

    // Row 2: Search Input + Brand Filter + Tag Filter (widths and gaps add up to 1868 px)
    let r2 = this.MakeRow(10.0);
    let searchBox = HubTextInput.Create();
    searchBox.SetDefaultText("Search name, brand, tag...");
    searchBox.SetText(this.m_searchQuery);
    searchBox.SetWidth(560.0);
    searchBox.Reparent(r2);
    this.m_searchInput = searchBox;

    this.AddBtn(r2, "SEARCH", 160.0, 74.0, 32, "search_go", 0, "", false);
    this.AddBtn(r2, "CLR", 100.0, 74.0, 32, "search_clr", 0, "", false);

    let brands = this.m_catalog.GetBrands();
    let curBrand = (this.m_brandIndex >= 0 && this.m_brandIndex < ArraySize(brands)) ? brands[this.m_brandIndex] : "ALL BRANDS";
    if StrLen(curBrand) > 18 {
      curBrand = StrLeft(curBrand, 17) + ".";
    };
    this.AddBtn(r2, "<", 64.0, 74.0, 36, "brand_prev", 0, "", false);
    this.AddBtn(r2, curBrand, 380.0, 74.0, 28, "brand_pick", 0, "", this.m_brandIndex > 0);
    this.AddBtn(r2, ">", 64.0, 74.0, 36, "brand_next", 0, "", false);

    let tagNames = this.m_catalog.GetTags();
    let curTag = (this.m_tagIndex >= 0 && this.m_tagIndex < ArraySize(tagNames)) ? UTF8StrUpper(tagNames[this.m_tagIndex]) : "ALL TAGS";
    if StrLen(curTag) > 15 {
      curTag = StrLeft(curTag, 14) + ".";
    };
    this.AddBtn(r2, "<", 64.0, 74.0, 36, "tag_prev", 0, "", false);
    this.AddBtn(r2, curTag, 328.0, 74.0, 28, "tag_pick", 0, "", this.m_tagIndex > 0);
    this.AddBtn(r2, ">", 64.0, 74.0, 36, "tag_next", 0, "", false);

    // Row 3: Primary EquipmentEx Slot Filters + FAV + Expandable MORE SLOTS toggle
    let r3 = this.MakeRow(8.0);
    let c = 0;
    while c <= 7 {
      this.AddBtn(r3, FHSlotHelper.GetCategoryName(c), 182.0, 62.0, 26, "cat", c, "", !this.m_favoritesOnly && this.m_category == c);
      c += 1;
    };
    this.AddBtn(r3, "FAV", 142.0, 62.0, 26, "fav_only", 0, "", this.m_favoritesOnly);
    this.AddBtn(r3, this.m_slotsExpanded ? "LESS ^" : "MORE v", 198.0, 62.0, 26, "slots_toggle", 0, "", this.m_slotsExpanded || this.m_category >= 8);

    // Optional Expanded Sub-Slots (shown on request)
    if this.m_slotsExpanded {
      let r3a = this.MakeRow(8.0);
      let ca = 8;
      while ca <= 15 {
        this.AddBtn(r3a, FHSlotHelper.GetCategoryName(ca), 226.0, 56.0, 24, "cat", ca, "", !this.m_favoritesOnly && this.m_category == ca);
        ca += 1;
      };
      let r3b = this.MakeRow(8.0);
      let cb = 16;
      while cb <= 22 {
        this.AddBtn(r3b, FHSlotHelper.GetCategoryName(cb), 260.0, 56.0, 24, "cat", cb, "", !this.m_favoritesOnly && this.m_category == cb);
        cb += 1;
      };
    };

    // Paginated Clothing List with square 1:1 icons (8 rows/page, or 6 when extra slots expanded)
    let pageSize = this.GetPageSize();
    let total = ArraySize(this.m_filtered);
    let totalPages = total > 0 ? ((total - 1) / pageSize) + 1 : 1;
    let startIdx = this.m_page * pageSize;
    let endIdx = startIdx + pageSize;
    if endIdx > total { endIdx = total; };

    let idx = startIdx;
    while idx < endIdx {
      let item = this.m_filtered[idx];
      let row = this.MakeRow(12.0);
      let isFav = this.m_catalog.IsFavorite(item.idStr);
      let slotShort = FHSlotHelper.GetSlotShortName(item.defaultSlot);

      let dispName = item.displayName;
      if StrLen(dispName) > 54 {
        dispName = StrLeft(dispName, 53) + ".";
      };
      let subText = s"\(slotShort)  •  \(item.brand)";
      if StrLen(subText) > 64 {
        subText = StrLeft(subText, 63) + ".";
      };
      subText += this.ListTags(item.tags, 100 - StrLen(subText));

      let iconRec = FHIconHelper.ResolveClothingIcon(item.recordID, isMale);
      let itemBtn = FHActionButton.MakeItemRow(
        row, dispName, subText, iconRec,
        1520.0, 114.0,
        "equip", idx, item.idStr,
        this, n"OnFHButtonClick"
      );
      ArrayPush(this.m_buttons, itemBtn);

      this.AddBtn(row, "SLOT", 190.0, 114.0, 30, "slot_pick", idx, item.idStr, false);
      this.AddBtn(row, isFav ? "FAV" : "+", 140.0, 114.0, 32, "fav_toggle", idx, item.idStr, isFav);
      idx += 1;
    };

    if total == 0 {
      this.AddLabel(this.MakeRow(18.0), "NOTHING MATCHES ALL OF THESE FILTERS TOGETHER");
      this.AddBtn(this.MakeRow(18.0), "CLEAR ALL FILTERS", 480.0, 74.0, 32, "filters_clr", 0, "", true);
    };

    this.m_fitToken += 1;
    this.FitIcons(this.m_fitToken, 0);

    // Pagination bar
    let pRow = this.MakeRow(18.0);
    this.AddBtn(pRow, "< PREV PAGE", 320.0, 68.0, 32, "page_prev", 0, "", false);
    let pText = new inkText();
    pText.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
    pText.SetFontSize(34);
    pText.SetTintColor(HDRColor(0.88, 0.84, 0.76, 1.0));
    pText.SetHorizontalAlignment(textHorizontalAlignment.Center);
    pText.SetVerticalAlignment(textVerticalAlignment.Center);
    pText.SetSize(1190.0, 68.0);
    pText.SetText(s"PAGE \(this.m_page + 1) / \(totalPages)   (\(total) MATCHES)");
    pText.Reparent(pRow);
    this.AddBtn(pRow, "NEXT PAGE >", 320.0, 68.0, 32, "page_next", 0, "", false);

    // Currently Equipped strip
    let eqTitle = new inkText();
    eqTitle.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
    eqTitle.SetFontStyle(n"Semi-Bold");
    eqTitle.SetFontSize(30);
    eqTitle.SetTintColor(HDRColor(0.92, 0.78, 0.30, 1.0));
    eqTitle.SetText("EQUIPPED ON DRAFT (CLICK TO REMOVE):");
    eqTitle.Reparent(this.m_panel);

    if IsDefined(this.m_prev) {
      let entries = this.m_prev.GetDraftEntries();
      let eqRow = this.MakeRow(10.0);
      let shown = 0;
      let ei = 0;
      while ei < ArraySize(entries) && shown < 10 {
        if shown == 5 {
          eqRow = this.MakeRow(10.0);
        };
        let ent = entries[ei];
        let shortS = FHSlotHelper.GetSlotShortName(ent.slotID);
        this.AddBtn(eqRow, s"× \(shortS)", 365.0, 56.0, 28, "unequip", ei, ent.slotStr, true);
        shown += 1;
        ei += 1;
      };
    };

    // Draft -> Apply / Save Look / Cancel footer
    this.BuildFooterBar();
  }

  private func BuildFooterBar() -> Void {
    let fRow = this.MakeRow(18.0);
    this.AddBtn(fRow, s"APPLY TO WINDOW \(this.m_selectedMannequin + 1)", 860.0, 84.0, 38, "apply_window", 0, "", true);
    this.AddBtn(fRow, "SAVE LOOKBOOK", 495.0, 84.0, 34, "save_lb", 0, "", false);
    this.AddBtn(fRow, "CANCEL DRAFT", 495.0, 84.0, 34, "cancel", 0, "", false);
  }

  private func BuildLookbookView() -> Void {
    let topRow = this.MakeRow(18.0);
    this.AddBtn(topRow, "< BACK TO CATALOG", 480.0, 74.0, 34, "mode_cat", 0, "", false);
    this.AddBtn(topRow, "+ SAVE CURRENT DRAFT AS LOOK", 680.0, 74.0, 34, "save_lb", 0, "", true);

    let lbs = this.m_sys.GetLookbooks();
    if ArraySize(lbs) == 0 {
      let empty = new inkText();
      empty.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
      empty.SetFontSize(38);
      empty.SetTintColor(HDRColor(0.78, 0.74, 0.66, 1.0));
      empty.SetText("No saved Lookbooks yet. Dress a model and click SAVE LOOKBOOK.");
      empty.Reparent(this.m_panel);
      return;
    };

    let i = 0;
    while i < ArraySize(lbs) && i < 12 {
      let lb = lbs[i];
      let rig = lb.isMale ? "MASC" : "FEM";
      let row = this.MakeRow(14.0);
      this.AddBtn(row, s"LOAD: \(lb.name)  [\(rig) | \(ArraySize(lb.entries)) pieces]", 1580.0, 74.0, 34, "apply_lb", i, "", false);
      this.AddBtn(row, "DELETE", 280.0, 74.0, 32, "del_lb", i, "", false);
      i += 1;
    };
  }

  // Click on POSE: every pose as a button, and which way the model faces
  private func BuildPoseView() -> Void {
    let topRow = this.MakeRow(18.0);
    this.AddBtn(topRow, "< BACK TO CATALOG", 420.0, 70.0, 30, "mode_cat", 0, "", false);
    this.AddLabel(topRow, "CHOOSE A POSE");

    let stance = IsDefined(this.m_prev) ? this.m_prev.GetDraftStanceIndex() : 0;
    let row = this.MakeRow(12.0);
    let i = 0;
    while i < FHPosePlayer.GetCount() {
      if i > 0 && i % 4 == 0 {
        row = this.MakeRow(12.0);
      };
      this.AddBtn(row, FHPosePlayer.GetName(i), 458.0, 84.0, 30, "stance_set", i, "", i == stance);
      i += 1;
    };

    this.AddLabel(this.MakeRow(18.0), "FACING IN THE WINDOW");
    let facing = IsDefined(this.m_prev) ? this.m_prev.GetDraftPoseIndex() : 0;
    let r2 = this.MakeRow(12.0);
    i = 0;
    while i < FashionHouseSystem.GetPoseCount() {
      this.AddBtn(r2, FashionHouseSystem.GetPoseName(i), 364.0, 84.0, 30, "facing_set", i, "", i == facing);
      i += 1;
    };
  }

  // The tags for a row in the clothes list, as many as fit; "+2" = two more
  private func ListTags(tags: array<String>, room: Int32) -> String {
    let text = "";
    let i = 0;
    while i < ArraySize(tags) {
      let next = Equals(text, "") ? "  •  Tags: " + tags[i] : ", " + tags[i];
      if StrLen(text) + StrLen(next) + 4 > room {
        return Equals(text, "") ? text : text + s" +\(ArraySize(tags) - i)";
      };
      text += next;
      i += 1;
    };
    return text;
  }

  private func AddLabel(parent: ref<inkCompoundWidget>, text: String) -> Void {
    let lbl = new inkText();
    lbl.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
    lbl.SetFontSize(30);
    lbl.SetTintColor(HDRColor(0.95, 0.88, 0.70, 1.0));
    lbl.SetText(text);
    lbl.Reparent(parent);
  }

  // The brands (or tags) that have clothes together with the other filters that are on, as places in the full list
  private func GetChoices(brands: Bool, out counts: array<Int32>) -> array<Int32> {
    let names = this.m_catalog.GetBrands();
    let brand = "ALL BRANDS";
    let tagNames = this.m_catalog.GetTags();
    let tagFilter = "ALL TAGS";
    if !brands && this.m_brandIndex > 0 && this.m_brandIndex < ArraySize(names) {
      brand = names[this.m_brandIndex];
    };
    if brands && this.m_tagIndex > 0 && this.m_tagIndex < ArraySize(tagNames) {
      tagFilter = tagNames[this.m_tagIndex];
    };
    let items = this.m_catalog.Filter(this.m_category, brand, tagFilter, this.m_searchQuery, this.m_favoritesOnly);
    counts = brands ? this.m_catalog.CountBrands(items) : this.m_catalog.CountTags(items);
    let choices: array<Int32>;
    let i = 0;
    while i < ArraySize(counts) {
      if i == 0 || counts[i] > 0 {
        ArrayPush(choices, i);
      };
      i += 1;
    };
    return choices;
  }

  // Which other filters are on, in words. "" = none
  private func DescribeFilters(brands: Bool) -> String {
    let text = "";
    if this.m_category > 0 {
      text += "   " + FHSlotHelper.GetCategoryName(this.m_category);
    };
    if this.m_favoritesOnly {
      text += "   FAV";
    };
    let names = brands ? this.m_catalog.GetTags() : this.m_catalog.GetBrands();
    let at = brands ? this.m_tagIndex : this.m_brandIndex;
    if at > 0 && at < ArraySize(names) {
      text += "   " + UTF8StrUpper(names[at]);
    };
    if NotEquals(this.m_searchQuery, "") {
      text += "   \"" + this.m_searchQuery + "\"";
    };
    if StrLen(text) > 50 {
      text = StrLeft(text, 49) + ".";
    };
    return text;
  }

  // The arrows next to the brand and the tag: the next one that has clothes
  private func StepChoice(brands: Bool, step: Int32) -> Void {
    let counts: array<Int32>;
    let choices = this.GetChoices(brands, counts);
    let size = ArraySize(choices);
    let current = brands ? this.m_brandIndex : this.m_tagIndex;
    let next = 0;
    let i = 0;
    if step > 0 {
      while i < size {
        if choices[i] > current {
          next = choices[i];
          break;
        };
        i += 1;
      };
    } else {
      next = choices[size - 1];
      i = size - 1;
      while i >= 0 {
        if choices[i] < current {
          next = choices[i];
          break;
        };
        i -= 1;
      };
    };
    if brands {
      this.m_brandIndex = next;
    } else {
      this.m_tagIndex = next;
    };
  }

  // Click on the brand or tag name in the catalog: all of them as buttons, with how many clothes each one has.
  // Those with nothing to show are left out
  private func BuildChoiceView(brands: Bool) -> Void {
    let names = brands ? this.m_catalog.GetBrands() : this.m_catalog.GetTags();
    let counts: array<Int32>;
    let choices = this.GetChoices(brands, counts);
    let current = brands ? this.m_brandIndex : this.m_tagIndex;
    let columns = brands ? 3 : 5;
    let width = brands ? 614.0 : 364.0;
    let maxLen = brands ? 28 : 14;
    let pageSize = brands ? 36 : 60;
    let pages = (ArraySize(choices) + pageSize - 1) / pageSize;
    if this.m_choicePage >= pages { this.m_choicePage = pages - 1; };
    if this.m_choicePage < 0 { this.m_choicePage = 0; };

    let topRow = this.MakeRow(18.0);
    this.AddBtn(topRow, "< BACK TO CATALOG", 420.0, 70.0, 30, "mode_cat", 0, "", false);
    this.AddBtn(topRow, "< PREV", 220.0, 70.0, 30, "choicepage", -1, "", false);
    this.AddBtn(topRow, "NEXT >", 220.0, 70.0, 30, "choicepage", 1, "", false);
    let what = brands ? "CHOOSE A BRAND" : "CHOOSE A TAG";
    this.AddLabel(topRow, s"\(what)   (\(ArraySize(choices) - 1) OF \(ArraySize(names) - 1), PAGE \(this.m_choicePage + 1) / \(pages))");

    let filters = this.DescribeFilters(brands);
    if NotEquals(filters, "") {
      let fRow = this.MakeRow(18.0);
      this.AddBtn(fRow, brands ? "SHOW ALL BRANDS" : "SHOW ALL TAGS", 420.0, 64.0, 28, "choice_all", 0, "", false);
      this.AddLabel(fRow, "ONLY THOSE WITH CLOTHES IN:" + filters);
    };

    let row = this.MakeRow(12.0);
    let col = 0;
    let i = this.m_choicePage * pageSize;
    while i < ArraySize(choices) && i < (this.m_choicePage + 1) * pageSize {
      if col == columns {
        row = this.MakeRow(12.0);
        col = 0;
      };
      let at = choices[i];
      let name = UTF8StrUpper(names[at]);
      if StrLen(name) > maxLen {
        name = StrLeft(name, maxLen - 1) + ".";
      };
      this.AddBtn(row, s"\(name) (\(counts[at]))", width, 64.0, 26, brands ? "brand_set" : "tag_set", at, "", at == current);
      col += 1;
      i += 1;
    };
  }

  private func BuildSlotOverrideView() -> Void {
    let topRow = this.MakeRow(18.0);
    this.AddBtn(topRow, "< BACK TO CATALOG", 420.0, 70.0, 30, "mode_cat", 0, "", false);
    this.AddBtn(topRow, this.m_overrideAllSlots ? "COMMON SLOTS ^" : "ALL 45+ SLOTS v", 380.0, 70.0, 28, "override_all_toggle", 0, "", this.m_overrideAllSlots);
    let lbl = new inkText();
    lbl.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
    lbl.SetFontSize(30);
    lbl.SetTintColor(HDRColor(0.95, 0.88, 0.70, 1.0));
    lbl.SetText(s"SLOT FOR: \(this.m_overrideItemName)");
    lbl.Reparent(topRow);

    let slots = this.m_overrideAllSlots ? FHSlotHelper.GetAllOutfitSlotIDs() : FHSlotHelper.GetCommonOutfitSlotIDs();
    let row = this.MakeRow(12.0);
    let col = 0;
    let i = 0;
    while i < ArraySize(slots) {
      if col == 5 {
        row = this.MakeRow(12.0);
        col = 0;
      };
      let sid = slots[i];
      let sName = FHSlotHelper.GetSlotShortName(sid);
      this.AddBtn(row, sName, 365.0, 64.0, 26, "equip_override", i, TDBID.ToStringDEBUG(sid), false);
      col += 1;
      i += 1;
    };
  }

  protected cb func OnFHButtonClick(evt: ref<inkPointerEvent>) -> Bool {
    if !evt.IsAction(n"click") {
      return false;
    };
    if this.m_applying {
      return true;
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
      if IsDefined(this.m_prev) {
        if this.m_prev.IsActive() {
          this.m_prev.CommitDraftToWindow();
          this.m_applying = true;
          this.m_applyTicks = 0;
          this.m_container.SetOpacity(0.35);
          this.BuildStageOverlays();
          this.ShowBusyPanel();
          this.WaitForWindow();
          return true;
        };
      };
      this.Close();
      return true;
    };
    if Equals(tag, "cancel") {
      if IsDefined(this.m_prev) {
        this.m_prev.ClosePreview();
      };
      this.Close();
      return true;
    };
    if Equals(tag, "mannequin") {
      if clicked.actionArg != this.m_selectedMannequin {
        this.m_selectedMannequin = clicked.actionArg;
        if IsDefined(this.m_prev) {
          this.m_prev.LoadDraftFromWindow(this.m_selectedMannequin);
        };
        this.RebuildUI();
      };
      return true;
    };
    if Equals(tag, "gender") {
      if IsDefined(this.m_prev) { this.m_prev.DraftToggleGender(); };
      this.RebuildUI();
      return true;
    };
    if Equals(tag, "finish") {
      if IsDefined(this.m_prev) { this.m_prev.DraftCycleFinish(); };
      this.RebuildUI();
      return true;
    };
    if Equals(tag, "pose") {
      this.m_viewMode = this.m_viewMode == 4 ? 0 : 4;
      this.RebuildUI();
      return true;
    };
    if Equals(tag, "stance_set") {
      if IsDefined(this.m_prev) { this.m_prev.DraftSetStance(clicked.actionArg); };
      this.RebuildUI();
      return true;
    };
    if Equals(tag, "facing_set") {
      if IsDefined(this.m_prev) { this.m_prev.DraftSetFacing(clicked.actionArg); };
      this.RebuildUI();
      return true;
    };
    if Equals(tag, "strip") {
      if IsDefined(this.m_prev) { this.m_prev.DraftStripAll(); };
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
      // Clears the search text and the brand and tag filters
      this.m_searchQuery = "";
      this.m_brandIndex = 0;
      this.m_tagIndex = 0;
      this.m_page = 0;
      this.RefreshFiltered();
      this.RebuildUI();
      return true;
    };
    if Equals(tag, "brand_next") || Equals(tag, "brand_prev") {
      this.StepChoice(true, Equals(tag, "brand_next") ? 1 : -1);
      this.m_page = 0;
      this.RefreshFiltered();
      this.RebuildUI();
      return true;
    };
    if Equals(tag, "tag_next") || Equals(tag, "tag_prev") {
      this.StepChoice(false, Equals(tag, "tag_next") ? 1 : -1);
      this.m_page = 0;
      this.RefreshFiltered();
      this.RebuildUI();
      return true;
    };
    if Equals(tag, "brand_pick") || Equals(tag, "tag_pick") {
      let brands = Equals(tag, "brand_pick");
      let counts: array<Int32>;
      let choices = this.GetChoices(brands, counts);
      let at = ArrayFindFirst(choices, brands ? this.m_brandIndex : this.m_tagIndex);
      this.m_choicePage = (at > 0 ? at : 0) / (brands ? 36 : 60);
      this.m_viewMode = brands ? 5 : 3;
      this.RebuildUI();
      return true;
    };
    if Equals(tag, "choicepage") {
      this.m_choicePage += clicked.actionArg;
      this.RebuildUI();
      return true;
    };
    if Equals(tag, "choice_all") || Equals(tag, "filters_clr") {
      // Switches the other filters off. In a picker its own choice stays
      if this.m_viewMode != 5 { this.m_brandIndex = 0; };
      if this.m_viewMode != 3 { this.m_tagIndex = 0; };
      this.m_category = 0;
      this.m_favoritesOnly = false;
      this.m_searchQuery = "";
      this.m_choicePage = 0;
      this.m_page = 0;
      this.RefreshFiltered();
      this.RebuildUI();
      return true;
    };
    if Equals(tag, "brand_set") || Equals(tag, "tag_set") {
      if Equals(tag, "brand_set") {
        this.m_brandIndex = clicked.actionArg;
      } else {
        this.m_tagIndex = clicked.actionArg;
      };
      this.m_viewMode = 0;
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
    if Equals(tag, "slots_toggle") {
      this.m_slotsExpanded = !this.m_slotsExpanded;
      this.m_page = 0;
      this.RefreshFiltered();
      this.RebuildUI();
      return true;
    };
    if Equals(tag, "override_all_toggle") {
      this.m_overrideAllSlots = !this.m_overrideAllSlots;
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
        if IsDefined(this.m_prev) {
          this.m_prev.DraftEquipItem(item.defaultSlot, item.idStr);
        };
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
      if TDBID.IsValid(sid) && NotEquals(this.m_overrideItemStr, "") && IsDefined(this.m_prev) {
        this.m_prev.DraftEquipItem(sid, this.m_overrideItemStr);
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
      if TDBID.IsValid(sid) && IsDefined(this.m_prev) {
        this.m_prev.DraftUnequipSlot(sid);
        this.RebuildUI();
      };
      return true;
    };
    if Equals(tag, "save_lb") {
      if IsDefined(this.m_prev) {
        this.m_prev.DraftSaveLookbook();
      };
      this.m_viewMode = 1;
      this.RebuildUI();
      return true;
    };
    if Equals(tag, "apply_lb") {
      if IsDefined(this.m_prev) {
        this.m_prev.DraftLoadLookbook(clicked.actionArg);
      };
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
