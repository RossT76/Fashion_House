// Fashion House - one shared handle to r6/storages/FashionHouse
// RedFileSystem grants a mod its folder once per game launch. Asking a second time revokes it,
// so every script must go through FHStorage.Get() and never call GetStorage itself.

module FashionHouse.Storage
import RedFileSystem.*

public class FHStorageService extends ScriptableService {
  private let m_asked: Bool;
  private let m_storage: ref<FileSystemStorage>;

  public func Storage() -> ref<FileSystemStorage> {
    if !this.m_asked {
      this.m_asked = true;
      this.m_storage = FileSystem.GetStorage("FashionHouse");
    };
    return this.m_storage;
  }
}

public abstract class FHStorage {
  public static func Get() -> ref<FileSystemStorage> {
    let service = GameInstance.GetScriptableServiceContainer().GetService(n"FashionHouse.Storage.FHStorageService") as FHStorageService;
    if !IsDefined(service) {
      return null;
    };
    return service.Storage();
  }
}

// Crash-loop protection. An outfit is saved before it is put on, so a garment that crashes the game would do so on every
// visit. Therefore: before each modded garment goes on, its name is written to loading.txt; once it has arrived safely, the
// file is emptied. If the name is still there at the next start, the game stopped while that garment was loading. It goes
// into skipped.txt and is left off from then on, until the player picks it again in the designer
public class FHGuardService extends ScriptableService {
  private let m_loaded: Bool;
  private let m_loading: String;
  private let m_skipped: array<String>;
  private let m_told: array<String>;
  private let m_keep: Bool;

  private func ReadLines(name: String) -> array<String> {
    let result: array<String>;
    let storage = FHStorage.Get();
    if IsDefined(storage) && Equals(storage.Exists(name), FileSystemStatus.True) {
      let file = storage.GetFile(name);
      if IsDefined(file) {
        for line in file.ReadAsLines() {
          let clean = StrReplace(line, "\r", "");
          if NotEquals(clean, "") {
            ArrayPush(result, clean);
          };
        };
      };
    };
    return result;
  }

  private func WriteLines(name: String, lines: array<String>) -> Bool {
    let storage = FHStorage.Get();
    if !IsDefined(storage) {
      return false;
    };
    let file = storage.GetFile(name);
    return IsDefined(file) && file.WriteLines(lines, FileSystemWriteMode.Truncate);
  }

  // Once per start of the game. This service lives on when a save is loaded
  private func Load() -> Void {
    if this.m_loaded {
      return;
    };
    this.m_loaded = true;
    this.m_skipped = this.ReadLines("skipped.txt");
    let left = this.ReadLines("loading.txt");
    for itemStr in left {
      if !ArrayContains(this.m_skipped, itemStr) {
        ArrayPush(this.m_skipped, itemStr);
      };
      FTLog(s"[FashionHouse] Guard: the game stopped while \(itemStr) was loading. It is left off from now on");
    };
    if ArraySize(left) > 0 {
      // First the list, then the note: a crash in between loses nothing
      this.WriteLines("skipped.txt", this.m_skipped);
      this.Note("");
    };
    FTLog(s"[FashionHouse] Guard: \(ArraySize(this.m_skipped)) garment(s) left off after a crash");
  }

  private func Note(itemStr: String) -> Void {
    let lines: array<String>;
    if NotEquals(itemStr, "") {
      ArrayPush(lines, itemStr);
    };
    this.m_loading = itemStr;
    if !this.WriteLines("loading.txt", lines) {
      FTLog("[FashionHouse] Guard: loading.txt could not be written, so there is no crash protection");
    };
  }

  public func Begin(itemStr: String) -> Void {
    this.Load();
    this.Note(itemStr);
  }

  // For a garment that never stopped loading: leave the note, so that it is left off next time
  public func Keep() -> Void {
    this.m_keep = true;
  }

  public func End() -> Void {
    if !this.m_keep && NotEquals(this.m_loading, "") {
      this.Note("");
    };
  }

  public func IsSkipped(itemStr: String) -> Bool {
    this.Load();
    return ArrayContains(this.m_skipped, itemStr);
  }

  // The player picked it again: give it another chance
  public func Forgive(itemStr: String) -> Void {
    this.Load();
    if ArrayContains(this.m_skipped, itemStr) {
      ArrayRemove(this.m_skipped, itemStr);
      ArrayRemove(this.m_told, itemStr);
      this.WriteLines("skipped.txt", this.m_skipped);
      FTLog(s"[FashionHouse] Guard: \(itemStr) gets another try");
    };
  }

  public func GetName(itemStr: String) -> String {
    let rec = TweakDBInterface.GetClothingRecord(TDBID.Create(itemStr));
    let name = IsDefined(rec) ? GetLocalizedTextByKey(rec.DisplayName()) : "";
    return Equals(name, "") ? StrAfterFirst(itemStr, "Items.") : name;
  }

  // On-screen message, once per garment and start of the game
  public func Tell(gi: GameInstance, itemStr: String) -> Void {
    if !this.IsSkipped(itemStr) || ArrayContains(this.m_told, itemStr) {
      return;
    };
    ArrayPush(this.m_told, itemStr);
    let msg: SimpleScreenMessage;
    msg.isShown = true;
    msg.duration = 10.0;
    msg.message = s"Fashion House: \"\(this.GetName(itemStr))\" was left off. The game stopped while it was loading last time.";
    GameInstance.GetBlackboardSystem(gi).Get(GetAllBlackboardDefs().UI_Notifications)
      .SetVariant(GetAllBlackboardDefs().UI_Notifications.OnscreenMessage, ToVariant(msg), true);
    FTLog(s"[FashionHouse] Guard: told the player about \(itemStr)");
  }
}

public abstract class FHGuard {
  public static func Get() -> ref<FHGuardService> {
    return GameInstance.GetScriptableServiceContainer().GetService(n"FashionHouse.Storage.FHGuardService") as FHGuardService;
  }
}
