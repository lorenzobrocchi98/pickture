/// Interface text in the supported languages (procedure §8.5, "Language").
///
/// Text uses `{name}` placeholders. Sentences avoid plural forms, so one
/// text works for every number.
class Strings {
  const Strings(this.languageCode);

  final String languageCode;

  static const List<String> supportedLanguages = ['en', 'it'];

  static const Map<String, String> languageNames = {
    'en': 'English',
    'it': 'Italiano',
  };

  /// Text for [key], with `{name}` placeholders replaced from [args].
  /// Missing text falls back to English, then to the key.
  String t(String key, [Map<String, Object> args = const {}]) {
    var text = _values[languageCode]?[key] ?? _values['en']![key] ?? key;
    args.forEach((name, value) {
      text = text.replaceAll('{$name}', '$value');
    });
    return text;
  }

  /// Keys of the English table, for tests.
  static Iterable<String> get keys => _values['en']!.keys;

  /// Text table for a language, for tests.
  static Map<String, String>? table(String code) => _values[code];

  static const Map<String, Map<String, String>> _values = {
    'en': {
      // General
      'appName': 'Pickture',
      'ok': 'OK',
      'cancel': 'Cancel',
      'retry': 'Try again',
      'keep': 'KEEP',
      'delete': 'DELETE',
      'undo': 'UNDO',
      'undone': 'Last decision reversed.',
      'nothingToUndo': 'There is no decision to undo.',
      'saveFailed': 'The decision could not be saved. Try again.',
      'photo': 'Photo',
      'photoFrom': 'Photo from {date}',
      'photoNoDate': 'Photo without a date',
      'unknownDate': 'Date unknown',
      'noDatePhotos': 'Photos without a date',
      'allPhotos': 'All photos',
      'errorTitle': 'Something went wrong',

      // Home
      'loadingPhotos': 'Reading your photo library…',
      'permissionTitle': 'Photo access is needed',
      'permissionBody':
          'Pickture shows your photos one at a time so that you can mark '
              'them KEEP or DELETE. Your photos stay on this device. Nothing '
              'is uploaded.',
      'permissionAllow': 'Allow access',
      'openSystemSettings': 'Open system settings',
      'emptyLibraryTitle': 'No photos found',
      'emptyLibraryBody': 'Your photo library has no photos to review.',
      'emptyLimitedBody':
          'Pickture can see only the photos you selected, and none are '
              'selected now.',
      'limitedAccessBody':
          'Pickture can see only the photos you selected. Other photos are '
              'not shown and are never changed.',
      'selectMorePhotos': 'Change selected photos',
      'accessiblePhotos': 'Accessible photos',
      'reviewed': 'Reviewed',
      'markedDelete': 'Marked DELETE',
      'reviewedOf': '{done} of {total} reviewed',
      'startReview': 'Start review',
      'continueReview': 'Continue review',
      'openDeletionList': 'Open deletion list ({n})',
      'byMonth': 'Photos by month',
      'selectMonthHint': 'Select a month to review only its photos.',
      'monthDetail': 'KEEP: {keep} · DELETE: {delete} · Not reviewed: {open}',
      'monthComplete': 'Review complete',

      // Swipe
      'photoXofY': 'Photo {x} of {y}',
      'swipeHint':
          'Swipe left for DELETE, right for KEEP. Nothing is deleted until '
              'you confirm in the deletion list.',
      'sessionComplete': 'Review complete',
      'sessionSummary': 'KEEP: {keep} · DELETE: {delete}',
      'noPhotosInScope': 'There are no photos in this group.',
      'backToHome': 'Back to home',

      // Review
      'reviewTitle': 'Deletion list',
      'reviewEmpty': 'No photos are marked DELETE.',
      'selectedCount': 'Photos selected for deletion: {n}',
      'reviewHint':
          'Open a photo to look at it. Use the undo button on a photo to '
              'remove it from this list and keep it.',
      'removeFromList': 'Remove from list and keep',
      'backToReview': 'Back',
      'deleteN': 'Delete ({n})',
      'clearList': 'Clear list',
      'clearListTitle': 'Clear the deletion list?',
      'clearListBody':
          'All photos in this list go back to "not reviewed". No photo is '
              'deleted.',
      'confirmTitle': 'Delete {n} photos?',
      'confirmBody':
          'Pickture will ask your device to delete only the photos in this '
              'list.\n\n'
              'Deletion can also remove these photos from synchronised '
              'libraries, such as iCloud Photos or Google Photos, on all your '
              'devices.\n\n'
              'On iPhone, deleted photos move to "Recently Deleted" for about '
              '30 days. On Android, deletion is usually permanent.\n\n'
              'Your device can show its own confirmation.',
      'confirmDelete': 'Delete {n}',
      'deleting': 'Waiting for the device to delete the photos…',
      'resultTitle': 'Deletion result',
      'resultDeleted': 'Deleted (confirmed by the device): {n}',
      'resultNotDeleted':
          'Not deleted (cancelled or failed): {n}. These photos stay in the '
              'deletion list.',
      'resultMissing':
          'Already missing from the library: {n}. They were removed from the '
              'list.',
      'resultError': 'Error: {error}',
      'keepThisPhoto': 'Keep this photo',
      'statusMarkedDelete': 'Marked DELETE',
      'statusKeep': 'Marked KEEP',

      // Statistics
      'statisticsTitle': 'Statistics',
      'statReviewed': 'Total photos reviewed',
      'statKeep': 'Marked KEEP',
      'statMarkedDelete': 'Marked DELETE, not yet deleted',
      'statDeleted': 'Successfully deleted',
      'statNotConfirmed': 'Deletions not confirmed by the device',
      'statSessions': 'Completed review sessions',
      'monthlyProgress': 'Monthly review progress',
      'noMonths': 'No photos to show.',
      'monthStats':
          '{done} of {total} reviewed · KEEP: {keep} · DELETE: {delete} · '
              'Deleted: {deleted}',

      // Settings
      'settingsTitle': 'Settings',
      'appearance': 'Appearance',
      'themeSystem': 'System',
      'themeLight': 'Light',
      'themeDark': 'Dark',
      'language': 'Language',
      'photoAccess': 'Photo access',
      'privacyAndData': 'Privacy and data',
      'privacyTitle': 'Privacy information',
      'resetProgress': 'Reset progress',
      'resetProgressHint': 'Remove all saved decisions and statistics.',
      'resetTitle': 'Reset all progress?',
      'resetBody':
          'This removes all review decisions, sessions and statistics saved '
              'by Pickture. Your photos are not changed.',
      'resetConfirm': 'Reset',
      'resetDone': 'Progress was reset.',
      'about': 'About',
      'appInfo': 'Application information',
      'aboutBody':
          'Pickture is a free photo-cleaning app. It has no accounts, no '
              'advertisements and no subscriptions. It works without an '
              'Internet connection.',

      // Privacy notice (procedure §14)
      'privacyReadsTitle': 'What Pickture reads',
      'privacyReadsBody':
          'The photos that you allow it to access: the image, a thumbnail, '
              'the library identifier and the creation date.',
      'privacyWhyTitle': 'Why it reads this information',
      'privacyWhyBody':
          'To show your photos one at a time, to group them by month, and to '
              'delete the photos that you confirm.',
      'privacyStoresTitle': 'What it stores',
      'privacyStoresBody':
          'On this device only: photo identifiers, your KEEP and DELETE '
              'decisions, review sessions, deletion results and your '
              'settings. Pickture does not copy your photos.',
      'privacyLeavesTitle': 'Does information leave the device?',
      'privacyLeavesBody':
          'No. Pickture has no account, no server, no analytics and no '
              'advertising. It does not need an Internet connection.',
      'privacyResetTitle': 'How to remove local data',
      'privacyResetBody':
          'Use Settings > Reset progress. Uninstalling the app also removes '
              'all its data.',
    },
    'it': {
      // Generale
      'appName': 'Pickture',
      'ok': 'OK',
      'cancel': 'Annulla',
      'retry': 'Riprova',
      'keep': 'TIENI',
      'delete': 'ELIMINA',
      'undo': 'ANNULLA',
      'undone': 'Ultima decisione annullata.',
      'nothingToUndo': 'Non ci sono decisioni da annullare.',
      'saveFailed': 'Impossibile salvare la decisione. Riprova.',
      'photo': 'Foto',
      'photoFrom': 'Foto del {date}',
      'photoNoDate': 'Foto senza data',
      'unknownDate': 'Data sconosciuta',
      'noDatePhotos': 'Foto senza data',
      'allPhotos': 'Tutte le foto',
      'errorTitle': 'Si è verificato un problema',

      // Home
      'loadingPhotos': 'Lettura della libreria foto…',
      'permissionTitle': 'Serve l\'accesso alle foto',
      'permissionBody':
          'Pickture mostra le tue foto una alla volta, così puoi segnarle '
              'TIENI o ELIMINA. Le foto restano su questo dispositivo. Niente '
              'viene caricato online.',
      'permissionAllow': 'Consenti accesso',
      'openSystemSettings': 'Apri impostazioni di sistema',
      'emptyLibraryTitle': 'Nessuna foto trovata',
      'emptyLibraryBody': 'La libreria non contiene foto da rivedere.',
      'emptyLimitedBody':
          'Pickture vede solo le foto selezionate, e al momento non ce ne '
              'sono.',
      'limitedAccessBody':
          'Pickture vede solo le foto selezionate. Le altre foto non sono '
              'mostrate e non vengono mai modificate.',
      'selectMorePhotos': 'Modifica foto selezionate',
      'accessiblePhotos': 'Foto accessibili',
      'reviewed': 'Revisionate',
      'markedDelete': 'Segnate ELIMINA',
      'reviewedOf': '{done} di {total} revisionate',
      'startReview': 'Inizia revisione',
      'continueReview': 'Continua revisione',
      'openDeletionList': 'Apri lista eliminazione ({n})',
      'byMonth': 'Foto per mese',
      'selectMonthHint': 'Scegli un mese per rivedere solo quelle foto.',
      'monthDetail':
          'TIENI: {keep} · ELIMINA: {delete} · Da rivedere: {open}',
      'monthComplete': 'Revisione completata',

      // Swipe
      'photoXofY': 'Foto {x} di {y}',
      'swipeHint':
          'Scorri a sinistra per ELIMINA, a destra per TIENI. Niente viene '
              'eliminato finché non confermi nella lista eliminazione.',
      'sessionComplete': 'Revisione completata',
      'sessionSummary': 'TIENI: {keep} · ELIMINA: {delete}',
      'noPhotosInScope': 'Non ci sono foto in questo gruppo.',
      'backToHome': 'Torna alla home',

      // Revisione
      'reviewTitle': 'Lista eliminazione',
      'reviewEmpty': 'Nessuna foto è segnata ELIMINA.',
      'selectedCount': 'Foto selezionate per l\'eliminazione: {n}',
      'reviewHint':
          'Apri una foto per guardarla. Usa il pulsante di annullamento su '
              'una foto per toglierla dalla lista e tenerla.',
      'removeFromList': 'Togli dalla lista e tieni',
      'backToReview': 'Indietro',
      'deleteN': 'Elimina ({n})',
      'clearList': 'Svuota lista',
      'clearListTitle': 'Svuotare la lista eliminazione?',
      'clearListBody':
          'Tutte le foto della lista tornano "da rivedere". Nessuna foto '
              'viene eliminata.',
      'confirmTitle': 'Eliminare {n} foto?',
      'confirmBody':
          'Pickture chiederà al dispositivo di eliminare solo le foto di '
              'questa lista.\n\n'
              'L\'eliminazione può rimuovere le foto anche dalle librerie '
              'sincronizzate, come Foto di iCloud o Google Foto, su tutti i '
              'tuoi dispositivi.\n\n'
              'Su iPhone le foto eliminate vanno in "Eliminati di recente" per '
              'circa 30 giorni. Su Android l\'eliminazione di solito è '
              'definitiva.\n\n'
              'Il dispositivo può mostrare una propria conferma.',
      'confirmDelete': 'Elimina {n}',
      'deleting': 'In attesa che il dispositivo elimini le foto…',
      'resultTitle': 'Risultato eliminazione',
      'resultDeleted': 'Eliminate (confermate dal dispositivo): {n}',
      'resultNotDeleted':
          'Non eliminate (annullate o non riuscite): {n}. Restano nella '
              'lista eliminazione.',
      'resultMissing':
          'Già assenti dalla libreria: {n}. Sono state tolte dalla lista.',
      'resultError': 'Errore: {error}',
      'keepThisPhoto': 'Tieni questa foto',
      'statusMarkedDelete': 'Segnata ELIMINA',
      'statusKeep': 'Segnata TIENI',

      // Statistiche
      'statisticsTitle': 'Statistiche',
      'statReviewed': 'Foto revisionate in totale',
      'statKeep': 'Segnate TIENI',
      'statMarkedDelete': 'Segnate ELIMINA, non ancora eliminate',
      'statDeleted': 'Eliminate con successo',
      'statNotConfirmed': 'Eliminazioni non confermate dal dispositivo',
      'statSessions': 'Sessioni di revisione completate',
      'monthlyProgress': 'Avanzamento mensile',
      'noMonths': 'Nessuna foto da mostrare.',
      'monthStats':
          '{done} di {total} revisionate · TIENI: {keep} · ELIMINA: {delete} '
              '· Eliminate: {deleted}',

      // Impostazioni
      'settingsTitle': 'Impostazioni',
      'appearance': 'Aspetto',
      'themeSystem': 'Sistema',
      'themeLight': 'Chiaro',
      'themeDark': 'Scuro',
      'language': 'Lingua',
      'photoAccess': 'Accesso alle foto',
      'privacyAndData': 'Privacy e dati',
      'privacyTitle': 'Informazioni sulla privacy',
      'resetProgress': 'Azzera avanzamento',
      'resetProgressHint': 'Rimuove tutte le decisioni e le statistiche.',
      'resetTitle': 'Azzerare tutto l\'avanzamento?',
      'resetBody':
          'Rimuove tutte le decisioni, le sessioni e le statistiche salvate '
              'da Pickture. Le tue foto non vengono modificate.',
      'resetConfirm': 'Azzera',
      'resetDone': 'Avanzamento azzerato.',
      'about': 'Informazioni',
      'appInfo': 'Informazioni sull\'app',
      'aboutBody':
          'Pickture è un\'app gratuita per pulire le foto. Non ha account, '
              'pubblicità o abbonamenti. Funziona senza connessione Internet.',

      // Informativa privacy (§14)
      'privacyReadsTitle': 'Cosa legge Pickture',
      'privacyReadsBody':
          'Le foto a cui consenti l\'accesso: l\'immagine, una miniatura, '
              'l\'identificativo nella libreria e la data di creazione.',
      'privacyWhyTitle': 'Perché legge queste informazioni',
      'privacyWhyBody':
          'Per mostrarti le foto una alla volta, raggrupparle per mese ed '
              'eliminare le foto che confermi.',
      'privacyStoresTitle': 'Cosa salva',
      'privacyStoresBody':
          'Solo su questo dispositivo: identificativi delle foto, le '
              'decisioni TIENI ed ELIMINA, le sessioni, i risultati delle '
              'eliminazioni e le impostazioni. Pickture non copia le foto.',
      'privacyLeavesTitle': 'Le informazioni lasciano il dispositivo?',
      'privacyLeavesBody':
          'No. Pickture non ha account, server, analisi statistiche o '
              'pubblicità. Non richiede una connessione Internet.',
      'privacyResetTitle': 'Come rimuovere i dati locali',
      'privacyResetBody':
          'Usa Impostazioni > Azzera avanzamento. Disinstallare l\'app '
              'rimuove anche tutti i suoi dati.',
    },
  };
}
