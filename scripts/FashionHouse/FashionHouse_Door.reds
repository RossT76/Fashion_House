// Fashion House — Enforces interactive open/close state on the studio entrance and bathroom doors
// Uses the proven DoorControllerPS pattern (both sides INTERACTIVE + auto-close).

@addMethod(Door)
private final func IsFashionHouseDoor() -> Bool {
  let pos: Vector4 = this.GetWorldPosition();
  let entrance: Vector4 = new Vector4(-2336.466, 15.54, 12.826, 1.0);
  let bathroom: Vector4 = new Vector4(-2322.67, 28.93, 12.83, 1.0);
  return Vector4.DistanceSquared(pos, entrance) <= 4.0 || Vector4.DistanceSquared(pos, bathroom) <= 1.0;
}

@addMethod(DoorControllerPS)
public final func EnforceFashionHouseInteractiveDoor() -> Bool {
  let changed: Bool = false;

  if NotEquals(this.m_doorProperties.m_doorType, EDoorType.INTERACTIVE) {
    this.m_doorProperties.m_doorType = EDoorType.INTERACTIVE;
    changed = true;
  };

  if NotEquals(this.m_doorProperties.m_doorTypeSideTwo, EDoorType.INTERACTIVE) {
    this.m_doorProperties.m_doorTypeSideTwo = EDoorType.INTERACTIVE;
    changed = true;
  };

  if !this.m_doorProperties.m_automaticallyClosesItself {
    this.m_doorProperties.m_automaticallyClosesItself = true;
    changed = true;
  };

  return changed;
}

// The entrance door's own casing appears about 1 m out of place, because the door is turned to face the street.
// It is hidden here; layout.py places a fixed copy in the right spot.
@addMethod(Door)
private final func HideFashionHouseEntranceCasing() -> Void {
  let entrance: Vector4 = new Vector4(-2336.466, 15.54, 12.826, 1.0);
  if Vector4.DistanceSquared(this.GetWorldPosition(), entrance) <= 1.0 {
    let casing: ref<IComponent> = this.FindComponentByName(n"casing");
    if IsDefined(casing) {
      casing.Toggle(false);
    };
  };
}

@wrapMethod(Door)
protected cb func OnGameAttached() -> Bool {
  let result: Bool = wrappedMethod();
  this.HideFashionHouseEntranceCasing();
  return result;
}

@wrapMethod(Door)
protected func ResolveGameplayState() -> Void {
  if this.IsFashionHouseDoor() {
    this.HideFashionHouseEntranceCasing();
    let ps: ref<DoorControllerPS> = this.GetDevicePS();
    if IsDefined(ps) {
      ps.EnforceFashionHouseInteractiveDoor();
    };
  };
  wrappedMethod();
}

@wrapMethod(Door)
protected cb func OnAreaEnter(evt: ref<AreaEnteredEvent>) -> Bool {
  if this.IsFashionHouseDoor() {
    this.HideFashionHouseEntranceCasing();
    let ps: ref<DoorControllerPS> = this.GetDevicePS();
    if IsDefined(ps) && ps.EnforceFashionHouseInteractiveDoor() {
      this.DetermineInteractionStateByTask();
    };
  };
  return wrappedMethod(evt);
}
