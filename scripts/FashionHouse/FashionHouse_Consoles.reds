// Fashion House — Native [F] World Interaction Prompts for the 4 Display Control Consoles
// Walk up to Console 1, 2, 3, or 4 inside the studio to see [F] Configure Mannequin 1..4 (no hotkey needed).

module FashionHouse.Consoles
import FashionHouse.Mannequins.*
import FashionHouse.UI.*

public class FHConsoleInputListener extends IScriptable {
  public let system: wref<FHConsoleInteractionSystem>;

  protected cb func OnAction(action: ListenerAction, consumer: ListenerActionConsumer) -> Bool {
    if IsDefined(this.system)
    && Equals(ListenerAction.GetType(action), gameinputActionType.BUTTON_PRESSED)
    && this.system.OnChoiceInput(ListenerAction.GetName(action)) {
      ListenerActionConsumer.Consume(consumer);
      return true;
    };
    return false;
  }
}

public class FHConsoleTickCallback extends DelayCallback {
  public let m_sys: wref<FHConsoleInteractionSystem>;

  public static func Create(sys: ref<FHConsoleInteractionSystem>) -> ref<FHConsoleTickCallback> {
    let cb = new FHConsoleTickCallback();
    cb.m_sys = sys;
    return cb;
  }

  public func Call() -> Void {
    if IsDefined(this.m_sys) {
      this.m_sys.TickConsoleProximity();
    };
  }
}

public class FHConsoleInteractionSystem extends ScriptableSystem {
  private let m_activePanel: Int32;
  private let m_hubVisible: Bool;
  private let m_hubVisibleSince: Float;
  private let m_tickRunning: Bool;
  private let m_input: ref<FHConsoleInputListener>;
  private let m_widget: wref<dialogWidgetGameController>;

  public static func GetInstance(gi: GameInstance) -> ref<FHConsoleInteractionSystem> {
    return GameInstance.GetScriptableSystemsContainer(gi).Get(n"FashionHouse.Consoles.FHConsoleInteractionSystem") as FHConsoleInteractionSystem;
  }

  private func OnAttach() -> Void {
    this.m_activePanel = -1;
    this.m_hubVisible = false;
  }

  private func OnPlayerAttach(request: ref<PlayerAttachRequest>) -> Void {
    this.m_activePanel = -1;
    this.m_hubVisible = false;
    this.StartTick();
  }

  private func OnDetach() -> Void {
    this.m_tickRunning = false;
    this.SetActivePanel(-1);
  }

  private func StartTick() -> Void {
    if this.m_tickRunning {
      return;
    };
    this.m_tickRunning = true;
    GameInstance.GetDelaySystem(this.GetGameInstance()).DelayCallback(FHConsoleTickCallback.Create(this), 0.25);
  }

  private func Now() -> Float {
    return EngineTime.ToFloat(GameInstance.GetSimTime(this.GetGameInstance()));
  }

  private func FindPanelInRange() -> Int32 {
    let gi = this.GetGameInstance();
    let player = GameInstance.GetPlayerSystem(gi).GetLocalPlayerMainGameObject();
    if !IsDefined(player) {
      return -1;
    };
    let menuSys = FashionHouseMenuSystem.GetInstance(gi);
    if IsDefined(menuSys) && menuSys.IsMenuOpen() {
      return -1;
    };
    let fhSys = FashionHouseSystem.GetInstance(gi);
    if !IsDefined(fhSys) {
      return -1;
    };

    let ppos = player.GetWorldPosition();
    let camSys = GameInstance.GetCameraSystem(gi);
    let camPos = Vector4(ppos.X, ppos.Y, ppos.Z + 1.60, 1.0);
    let camFwd = Vector4.Normalize(camSys.GetActiveCameraForward());

    let bestIdx = -1;
    let bestScore = 0.65; // ~50-degree look-at cone around crosshair
    let maxDist = 1.85;   // Comfortable reach in front of the 0.8.5 console pedestals
    let i = 0;
    while i < 4 {
      let panelBase = fhSys.GetPanelPosition(i);
      let d = Vector4.Distance(ppos, panelBase);
      if d <= maxDist {
        let tabletPos = Vector4(panelBase.X, panelBase.Y, panelBase.Z + 0.95, 1.0);
        let toTablet = Vector4.Normalize(tabletPos - camPos);
        let aimDot = Vector4.Dot(camFwd, toTablet);
        if aimDot > bestScore {
          bestScore = aimDot;
          bestIdx = i;
        };
      };
      i += 1;
    };
    return bestIdx;
  }

  public func TickConsoleProximity() -> Void {
    if !this.m_tickRunning {
      return;
    };
    let found = this.FindPanelInRange();
    if found != this.m_activePanel {
      this.SetActivePanel(found);
    };
    GameInstance.GetDelaySystem(this.GetGameInstance()).DelayCallback(FHConsoleTickCallback.Create(this), 0.25);
  }

  private func SetActivePanel(panelIdx: Int32) -> Void {
    let gi = this.GetGameInstance();
    let player = GameInstance.GetPlayerSystem(gi).GetLocalPlayerMainGameObject();
    let hadPanel = this.m_activePanel >= 0;
    let hasPanel = panelIdx >= 0;
    this.m_activePanel = panelIdx;

    if hasPanel && !hadPanel {
      if IsDefined(player) && !IsDefined(this.m_input) {
        this.m_input = new FHConsoleInputListener();
        this.m_input.system = this;
        player.RegisterInputListener(this.m_input, n"ChoiceApply");
      };
    } else if !hasPanel && hadPanel {
      if IsDefined(player) && IsDefined(this.m_input) {
        player.UnregisterInputListener(this.m_input, n"ChoiceApply");
      };
      this.m_input = null;
    };
    this.RefreshHub();
  }

  private func RefreshHub() -> Void {
    let board = GameInstance.GetBlackboardSystem(this.GetGameInstance()).Get(GetAllBlackboardDefs().UIInteractions);
    if !IsDefined(board) {
      return;
    };
    let value = board.GetVariant(GetAllBlackboardDefs().UIInteractions.DialogChoiceHubs);
    if IsDefined(this.m_widget) {
      this.m_widget.FHConsoleRefresh(value);
    } else {
      board.SetVariant(GetAllBlackboardDefs().UIInteractions.DialogChoiceHubs, value, true);
    };
  }

  public func InjectHub(widget: ref<dialogWidgetGameController>, value: Variant) -> Variant {
    this.m_widget = widget;
    let data: DialogChoiceHubs = FromVariant<DialogChoiceHubs>(value);
    let i = ArraySize(data.choiceHubs) - 1;
    while i >= 0 {
      if data.choiceHubs[i].id == 88420001 {
        ArrayErase(data.choiceHubs, i);
      };
      i -= 1;
    };

    let wasVisible = this.m_hubVisible;
    this.m_hubVisible = this.m_activePanel >= 0 && ArraySize(data.choiceHubs) == 0;
    if !this.m_hubVisible {
      return ToVariant(data);
    };
    if !wasVisible {
      this.m_hubVisibleSince = this.Now();
    };

    let hub: ListChoiceHubData;
    hub.id = 88420001;
    hub.title = s"DISPLAY CONSOLE \(this.m_activePanel + 1)";
    hub.activityState = EVisualizerActivityState.Active;

    let choice: ListChoiceData;
    choice.localizedName = s"Style Window Mannequin \(this.m_activePanel + 1)";
    choice.inputActionName = n"None";
    choice.type.SetType(gameinteractionsChoiceType.QuestImportant);

    ArrayPush(hub.choices, choice);
    ArrayPush(data.choiceHubs, hub);
    return ToVariant(data);
  }

  public func IsHubVisible() -> Bool {
    return this.m_hubVisible;
  }

  public func OnChoiceInput(action: CName) -> Bool {
    if !this.m_hubVisible || this.m_activePanel < 0 {
      return false;
    };
    if !Equals(action, n"ChoiceApply") {
      return false;
    };
    if this.Now() - this.m_hubVisibleSince < 0.20 {
      return true;
    };
    let panelIdx = this.m_activePanel;
    this.SetActivePanel(-1);
    let menuSys = FashionHouseMenuSystem.GetInstance(this.GetGameInstance());
    if IsDefined(menuSys) {
      menuSys.OpenForMannequin(panelIdx);
    };
    return true;
  }
}

@addMethod(dialogWidgetGameController)
public func FHConsoleRefresh(value: Variant) -> Void {
  this.OnDialogsData(value);
}

@addMethod(dialogWidgetGameController)
public func FHConsoleFocus() -> Void {
  this.OnDialogsActivateHub(88420001);
  this.OnDialogsSelectIndex(0);
}

@wrapMethod(InteractionUIBase)
protected cb func OnDialogsData(value: Variant) -> Bool {
  let widget = this as dialogWidgetGameController;
  if !IsDefined(widget) {
    return wrappedMethod(value);
  };
  let player = this.GetPlayerControlledObject();
  if !IsDefined(player) {
    return wrappedMethod(value);
  };
  let sys = FHConsoleInteractionSystem.GetInstance(player.GetGame());
  if !IsDefined(sys) {
    return wrappedMethod(value);
  };
  let result = wrappedMethod(sys.InjectHub(widget, value));
  if sys.IsHubVisible() {
    widget.FHConsoleFocus();
  };
  return result;
}
