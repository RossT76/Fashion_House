// Fashion House — the bathroom tap's prompt.
// The game builds its modern taps on the toilet, so their prompt says "Flush". Only our tap is changed, to "Use".

@addMethod(Flush)
public final func SetFashionHouseTapPrompt() -> Void {
  this.interactionChoice.choiceMetaData.tweakDBName = "Use";
}

@wrapMethod(ToiletControllerPS)
protected final func ActionFlush() -> ref<Flush> {
  let action: ref<Flush> = wrappedMethod();
  let owner: wref<GameObject> = this.GetOwnerEntityWeak() as GameObject;
  if IsDefined(action) && IsDefined(owner) {
    let tap: Vector4 = Vector4(-2321.99, 29.85, 13.86, 1.0);
    if Vector4.DistanceSquared(owner.GetWorldPosition(), tap) <= 0.25 {
      action.SetFashionHouseTapPrompt();
    };
  };
  return action;
}
