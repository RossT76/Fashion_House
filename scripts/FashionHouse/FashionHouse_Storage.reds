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
