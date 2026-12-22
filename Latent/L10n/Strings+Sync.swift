extension Strings {
    /// Sync with the phone (SPEC §4.1). The same wording as in the web app.
    enum Sync {
        static let section = LText(ru: "Синхронизация с телефоном", en: "Sync with the phone")
        static let about = LText(ru: "Общий прогресс", en: "Shared progress")
        static let aboutHint = LText(
            ru: "Прогресс на Mac и телефоне станет общим через твоё закрытое хранилище latent-data на GitHub. Пока ключа нет, приложение никуда ничего не отправляет.",
            en: "Your progress on the Mac and the phone becomes one through your private latent-data repository on GitHub. Without a key the app sends nothing anywhere.")
        static let create = LText(ru: "Создать ключ на GitHub", en: "Create a key on GitHub")
        static let key = LText(ru: "Ключ GitHub", en: "GitHub key")
        static let keyHint = LText(
            ru: "Хранится только в связке ключей Mac и не попадает в копии.",
            en: "Stored only in the Mac keychain, never in backups.")
        static let connect = LText(ru: "Подключить", en: "Connect")
        static let checking = LText(ru: "Проверяю…", en: "Checking…")
        static let connected = LText(ru: "Ключ подошёл, синхронизация включена", en: "The key works, sync is on")
        static let state = LText(ru: "Состояние", en: "Status")
        static let busy = LText(ru: "Синхронизирую…", en: "Syncing…")
        static let never = LText(ru: "Ещё не синхронизировано", en: "Not synced yet")
        static let last = LText(ru: "Синхронизировано %@", en: "Synced %@")
        static let go = LText(ru: "Синхронизировать", en: "Sync now")
        static let off = LText(ru: "Отключить", en: "Turn off")
        static let offDone = LText(ru: "Синхронизация отключена, данные остались на месте", en: "Sync is off, your data stays here")
        static let attention = LText(ru: "Синхронизация остановилась", en: "Sync has stopped")
        static let phone = LText(ru: "Latent на телефоне", en: "Latent on the phone")
        static let phoneHint = LText(
            ru: "Открой на iPhone в Safari aitela3d.github.io/latent, нажми «Поделиться» и «На экран „Домой“», затем вставь тот же ключ в настройках.",
            en: "Open aitela3d.github.io/latent in Safari on the iPhone, tap Share and “Add to Home Screen”, then paste the same key in its settings.")
        static let importNote = LText(
            ru: "Синхронизация включена: к загруженной копии добавится прогресс из хранилища.",
            en: "Sync is on: progress from the repository will be added to the loaded copy.")
        static let resetNote = LText(
            ru: "Синхронизация на этом Mac отключится, телефон и хранилище не изменятся.",
            en: "Sync turns off on this Mac; the phone and the repository don’t change.")

        static let errorPassing = LText(
            ru: "Не получилось проверить ключ: нет связи с GitHub. Попробуй ещё раз чуть позже.",
            en: "Couldn’t check the key: GitHub is unreachable. Try again a little later.")

        static func error(_ error: SyncError) -> LText {
            switch error {
            case .token:
                LText(
                    ru: "Ключ больше не действует или введён не полностью. Создай новый.",
                    en: "The key has expired or is incomplete. Create a new one.")
            case .access:
                LText(
                    ru: "У ключа не хватает прав. Нужен доступ к latent-data: Contents, Read and write.",
                    en: "The key lacks rights. It needs access to latent-data: Contents, Read and write.")
            case .noRepo:
                LText(
                    ru: "Ключ верный, но хранилища latent-data он не видит. Проверь, что оно выбрано в настройках ключа.",
                    en: "The key is valid but can’t see latent-data. Check that it is selected in the key’s settings.")
            case .isPublic:
                LText(
                    ru: "Хранилище latent-data открыто для всех. Сделай его закрытым (Private) и попробуй ещё раз.",
                    en: "The latent-data repository is public. Make it private and try again.")
            case .limit:
                LText(
                    ru: "GitHub просит подождать. Попробую сам чуть позже, данные целы.",
                    en: "GitHub asks to wait. It will retry by itself, your data is safe.")
            case .offline:
                LText(
                    ru: "Нет связи. Отправлю, когда появится интернет.",
                    en: "No connection. It will send when you’re back online.")
            case .server:
                LText(
                    ru: "GitHub не ответил как надо. Попробую позже, данные целы.",
                    en: "GitHub didn’t answer properly. It will retry later, your data is safe.")
            case .conflict:
                LText(
                    ru: "Другое устройство писало в ту же минуту. Попробую ещё раз позже, данные целы.",
                    en: "Another device was writing at the same moment. It will retry later, your data is safe.")
            case .storage:
                LText(
                    ru: "Mac не дал сохранить данные или ключ. Проверь свободное место и попробуй ещё раз.",
                    en: "The Mac didn’t let the data or the key be saved. Check free space and try again.")
            case .newer:
                LText(
                    ru: "На другом устройстве стоит новая версия Latent. Обнови приложение здесь.",
                    en: "Another device has a newer Latent. Update the app here.")
            }
        }

        static let justNow = LText(ru: "только что", en: "just now")
        static let minutesAgo = LPlural(
            ruOne: "%d минуту назад", ruFew: "%d минуты назад", ruMany: "%d минут назад", enOne: "%d minute ago",
            enOther: "%d minutes ago")
        static let hoursAgo = LPlural(
            ruOne: "%d час назад", ruFew: "%d часа назад", ruMany: "%d часов назад", enOne: "%d hour ago",
            enOther: "%d hours ago")
        static let daysAgo = LPlural(
            ruOne: "%d день назад", ruFew: "%d дня назад", ruMany: "%d дней назад", enOne: "%d day ago",
            enOther: "%d days ago")

        static func ago(_ seconds: Double, _ lang: Lang) -> String {
            let minutes = Int(seconds / 60)
            if minutes < 1 { return justNow(lang) }
            if minutes < 60 { return minutesAgo(minutes, lang) }
            return minutes < 1440 ? hoursAgo(minutes / 60, lang) : daysAgo(minutes / 1440, lang)
        }
    }
}
