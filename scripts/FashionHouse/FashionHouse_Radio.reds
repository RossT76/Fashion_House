// Fashion House - the display on the fitting room radio.
// In game (1 Jan 2027) the radio played but its floating display was missing. So each time this radio starts to play,
// its display is switched off, on again and refreshed. Only our radio is touched, found by its position: update it if the radio moves.

public class FHRadioDisplayCallback extends DelayCallback {
  public let m_radio: wref<Radio>;
  public let m_step: Int32;

  public static func Create(radio: ref<Radio>, step: Int32) -> ref<FHRadioDisplayCallback> {
    let cb = new FHRadioDisplayCallback();
    cb.m_radio = radio;
    cb.m_step = step;
    return cb;
  }

  public func Call() -> Void {
    let radio: ref<Radio> = this.m_radio;
    if IsDefined(radio) {
      radio.FHRestartDisplay(this.m_step);
    };
  }
}

@addField(Radio)
private let fhDisplayBusy: Bool;

@addMethod(Radio)
public final func IsFashionHouseRadio() -> Bool {
  return Vector4.DistanceSquared(this.GetWorldPosition(), Vector4(-2335.958, 28.93, 14.925, 1.0)) <= 0.25;
}

@addMethod(Radio)
private final func FHNextDisplayStep(step: Int32, delay: Float) -> Void {
  GameInstance.GetDelaySystem(this.GetGame()).DelayCallback(FHRadioDisplayCallback.Create(this, step), delay, false);
}

@addMethod(Radio)
public final func FHRestartDisplay(step: Int32) -> Void {
  let screen: ref<IComponent> = this.FindComponentByName(n"screen");
  if !IsDefined(this.m_uiComponent) || !this.GetDevicePS().IsON() {
    FTLog(s"[FashionHouse] Radio display: not restarted, part=\(IsDefined(this.m_uiComponent)) on=\(this.GetDevicePS().IsON())");
    // never leave it switched off
    if IsDefined(this.m_uiComponent) {
      this.m_uiComponent.Toggle(true);
    };
    this.fhDisplayBusy = false;
    return;
  };
  if step == 0 {
    FTLog(s"[FashionHouse] Radio display before: part on=\(this.m_uiComponent.IsEnabled()) screen=\(IsDefined(screen)) screen on=\(IsDefined(screen) && screen.IsEnabled()) ready=\(this.IsReadyForUI())");
    this.m_uiComponent.Toggle(false);
    this.FHNextDisplayStep(1, 0.20);
    return;
  };
  if step == 1 {
    if IsDefined(screen) {
      screen.Toggle(true);
    };
    this.m_uiComponent.Toggle(true);
    this.FHNextDisplayStep(2, 1.00);
    return;
  };
  this.m_isUIdirty = true;
  this.RefreshUI();
  this.fhDisplayBusy = false;
  FTLog(s"[FashionHouse] Radio display after: part on=\(this.m_uiComponent.IsEnabled()) screen on=\(IsDefined(screen) && screen.IsEnabled()) ready=\(this.IsReadyForUI())");
}

// Runs when the radio loads, when V switches it on, and when V comes back into the shop
@wrapMethod(Radio)
protected func TurnOnDevice() -> Void {
  wrappedMethod();
  if !this.fhDisplayBusy && this.IsFashionHouseRadio() {
    this.fhDisplayBusy = true;
    this.FHNextDisplayStep(0, 0.50);
  };
}

@wrapMethod(RadioInkGameController)
public func Refresh(state: EDeviceStatus) -> Void {
  wrappedMethod(state);
  let radio: ref<Radio> = this.GetOwner();
  if IsDefined(radio) && radio.IsFashionHouseRadio() {
    FTLog(s"[FashionHouse] Radio display drawn: state=\(EnumInt(state)) station=\(radio.GetDevicePS().GetActiveStationName())");
  };
}
