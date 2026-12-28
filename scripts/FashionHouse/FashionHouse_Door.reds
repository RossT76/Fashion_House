// Fashion House — Enforces interactive open/close state on the studio entrance door
// Uses the proven DoorControllerPS pattern (both sides INTERACTIVE + auto-close).

@addMethod(Door)
private final func IsFashionHouseEntranceDoor() -> Bool {
  let targetPos: Vector4 = new Vector4(-2336.466, 15.612, 12.826, 1.0);
  return Vector4.DistanceSquared(this.GetWorldPosition(), targetPos) <= 4.0;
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

@wrapMethod(Door)
protected func ResolveGameplayState() -> Void {
  if this.IsFashionHouseEntranceDoor() {
    let ps: ref<DoorControllerPS> = this.GetDevicePS();
    if IsDefined(ps) {
      ps.EnforceFashionHouseInteractiveDoor();
    };
  };
  wrappedMethod();
}

@wrapMethod(Door)
protected cb func OnAreaEnter(evt: ref<AreaEnteredEvent>) -> Bool {
  if this.IsFashionHouseEntranceDoor() {
    let ps: ref<DoorControllerPS> = this.GetDevicePS();
    if IsDefined(ps) && ps.EnforceFashionHouseInteractiveDoor() {
      this.DetermineInteractionStateByTask();
    };
  };
  return wrappedMethod(evt);
}
