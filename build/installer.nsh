; Adds the app to the "Open with" list of .ino files. The program that opens them today stays the default.
!macro customInstall
  WriteRegStr SHELL_CONTEXT "Software\Classes\Pinmira.Sketch" "" "Arduino sketch"
  WriteRegStr SHELL_CONTEXT "Software\Classes\Pinmira.Sketch\DefaultIcon" "" "$appExe,0"
  WriteRegStr SHELL_CONTEXT "Software\Classes\Pinmira.Sketch\shell\open\command" "" '"$appExe" "%1"'
  WriteRegStr SHELL_CONTEXT "Software\Classes\.ino\OpenWithProgids" "Pinmira.Sketch" ""
  !insertmacro dropInstallerCopy
!macroend
!macro customUnInstall
  DeleteRegKey SHELL_CONTEXT "Software\Classes\Pinmira.Sketch"
  DeleteRegValue SHELL_CONTEXT "Software\Classes\.ino\OpenWithProgids" "Pinmira.Sketch"
  ; Only when nothing else is in them: other programs may have their own entries here.
  DeleteRegKey /ifempty SHELL_CONTEXT "Software\Classes\.ino\OpenWithProgids"
  DeleteRegKey /ifempty SHELL_CONTEXT "Software\Classes\.ino"
  !insertmacro dropInstallerCopy
!macroend

; electron-builder keeps a copy of the whole Setup file for an automatic updater. This app has none.
!macro dropInstallerCopy
  SetShellVarContext current
  Delete "$LOCALAPPDATA\pinmira-updater\installer.exe"
  RMDir "$LOCALAPPDATA\pinmira-updater"
  ${if} $installMode == "all"
    SetShellVarContext all
  ${endif}
!macroend

; The Turkish texts that come with NSIS and electron-builder have many spelling mistakes; these replace them.
!macro customHeader
  !pragma warning push
  !pragma warning disable 6030 ; "set multiple times": that is what is wanted here
  !define TR "LangString"
  !ifndef BUILD_UNINSTALLER
    ${TR} MUI_TEXT_DIRECTORY_TITLE 1055 "Kurulum Klasörü"
    ${TR} MUI_TEXT_DIRECTORY_SUBTITLE 1055 "$(^NameDA) programının kurulacağı klasörü seçin."
    ${TR} MUI_TEXT_INSTALLING_TITLE 1055 "Kuruluyor"
    ${TR} MUI_TEXT_INSTALLING_SUBTITLE 1055 "$(^NameDA) kurulurken lütfen bekleyin."
    ${TR} MUI_TEXT_FINISH_TITLE 1055 "Kurulum Tamamlandı"
    ${TR} MUI_TEXT_FINISH_SUBTITLE 1055 "Kurulum başarıyla tamamlandı."
    ${TR} MUI_TEXT_ABORT_TITLE 1055 "Kurulum İptal Edildi"
    ${TR} MUI_TEXT_ABORT_SUBTITLE 1055 "Kurulum tamamlanamadı."
    ${TR} MUI_TEXT_FINISH_INFO_TITLE 1055 "$(^NameDA) kuruldu"
    ${TR} MUI_TEXT_FINISH_INFO_TEXT 1055 "$(^NameDA) bilgisayarınıza kuruldu.$\r$\n$\r$\nKurulumu kapatmak için Bitir düğmesine basın."
    ${TR} MUI_TEXT_FINISH_INFO_REBOOT 1055 "$(^NameDA) kurulumunun tamamlanması için bilgisayarın yeniden başlatılması gerekiyor. Şimdi yeniden başlatmak ister misiniz?"
    ${TR} MUI_TEXT_FINISH_REBOOTNOW 1055 "Şimdi yeniden başlat"
    ${TR} MUI_TEXT_FINISH_REBOOTLATER 1055 "Daha sonra kendim başlatacağım"
    ${TR} MUI_TEXT_FINISH_RUN 1055 "$(^NameDA) programını &çalıştır"
  !else
    ${TR} MUI_UNTEXT_WELCOME_INFO_TITLE 1055 "$(^NameDA) kaldırılacak"
    ${TR} MUI_UNTEXT_WELCOME_INFO_TEXT 1055 "Bu sihirbaz $(^NameDA) programını bilgisayarınızdan kaldırır.$\r$\n$\r$\nBaşlamadan önce $(^NameDA) programının kapalı olduğundan emin olun. Kendi programlarınız ve ayarlarınız silinmez.$\r$\n$\r$\n$_CLICK"
    ${TR} MUI_UNTEXT_UNINSTALLING_TITLE 1055 "Kaldırılıyor"
    ${TR} MUI_UNTEXT_UNINSTALLING_SUBTITLE 1055 "$(^NameDA) kaldırılırken lütfen bekleyin."
    ${TR} MUI_UNTEXT_FINISH_TITLE 1055 "Kaldırma Tamamlandı"
    ${TR} MUI_UNTEXT_FINISH_SUBTITLE 1055 "Program başarıyla kaldırıldı."
    ${TR} MUI_UNTEXT_ABORT_TITLE 1055 "Kaldırma İptal Edildi"
    ${TR} MUI_UNTEXT_ABORT_SUBTITLE 1055 "Kaldırma tamamlanamadı."
    ${TR} MUI_UNTEXT_FINISH_INFO_TITLE 1055 "$(^NameDA) kaldırıldı"
    ${TR} MUI_UNTEXT_FINISH_INFO_TEXT 1055 "$(^NameDA) bilgisayarınızdan kaldırıldı.$\r$\n$\r$\nSihirbazı kapatmak için Bitir düğmesine basın."
    ${TR} MUI_UNTEXT_FINISH_INFO_REBOOT 1055 "Kaldırma işleminin tamamlanması için bilgisayarın yeniden başlatılması gerekiyor. Şimdi yeniden başlatmak ister misiniz?"
  !endif
  ${TR} chooseInstallationOptions 1055 "Kurulum Seçenekleri"
  ${TR} chooseUninstallationOptions 1055 "Kaldırma Seçenekleri"
  ${TR} whichInstallationShouldBeRemoved 1055 "Hangi kurulum kaldırılsın?"
  ${TR} whoShouldThisApplicationBeInstalledFor 1055 "Bu program kimler için kurulsun?"
  ${TR} selectUserMode 1055 "Programı yalnız kendiniz için mi yoksa bu bilgisayardaki bütün kullanıcılar için mi kuracağınızı seçin."
  ${TR} whichInstallationRemove 1055 "Bu program hem bütün kullanıcılar için hem de yalnız sizin için kurulmuş.$\r$\nHangisini kaldırmak istiyorsunuz?"
  ${TR} freshInstallForAll 1055 "Bütün kullanıcılar için yeni kurulum (yönetici izni ister)."
  ${TR} freshInstallForCurrent 1055 "Yalnız bu kullanıcı için yeni kurulum."
  ${TR} onlyForMe 1055 "Yalnız &benim için"
  ${TR} forAll 1055 "Bu bilgisayarı kullanan &herkes için"
  ${TR} loginWithAdminAccount 1055 "Devam etmek için yönetici hesabıyla oturum açmanız gerekiyor."
  ${TR} perUserInstallExists 1055 "Program bu kullanıcı için zaten kurulu."
  ${TR} perUserInstall 1055 "Program bu kullanıcı için kurulu."
  ${TR} perMachineInstallExists 1055 "Program bütün kullanıcılar için zaten kurulu."
  ${TR} perMachineInstall 1055 "Program bütün kullanıcılar için kurulu."
  ${TR} reinstallUpgrade 1055 "Üzerine kurulacak veya yükseltilecek."
  ${TR} uninstall 1055 "Kaldırılacak."
  ${TR} win7Required 1055 "Windows 7 veya üstü gerekir."
  ${TR} x64WinRequired 1055 "64 bit Windows gerekir."
  ${TR} appRunning 1055 "${PRODUCT_NAME} şu an çalışıyor.$\r$\nKapatmak için Tamam düğmesine basın."
  ${TR} appCannotBeClosed 1055 "${PRODUCT_NAME} kapatılamadı.$\r$\nLütfen elle kapatın, sonra devam etmek için Yeniden Dene düğmesine basın."
  ${TR} installing 1055 "Kuruluyor, lütfen bekleyin..."
  ${TR} areYouSureToUninstall 1055 "${PRODUCT_NAME} programını kaldırmak istediğinize emin misiniz?"
  ${TR} decompressionFailed 1055 "Dosyalar açılamadı. Lütfen kurulum dosyasını yeniden indirip çalıştırın."
  ${TR} uninstallFailed 1055 "Eski sürüm kaldırılamadı. Lütfen kurulumu yeniden çalıştırın."
  ${TR} appClosing 1055 "Çalışan ${PRODUCT_NAME} kapatılıyor..."
  !undef TR
  !pragma warning pop
!macroend
