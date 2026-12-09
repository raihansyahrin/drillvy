import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_id.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('id'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Drillvy'**
  String get appTitle;

  /// No description provided for @tabOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get tabOffline;

  /// No description provided for @tabOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get tabOnline;

  /// No description provided for @newActivity.
  ///
  /// In en, this message translates to:
  /// **'New activity'**
  String get newActivity;

  /// No description provided for @fieldDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get fieldDate;

  /// No description provided for @fieldHoleId.
  ///
  /// In en, this message translates to:
  /// **'Hole ID'**
  String get fieldHoleId;

  /// No description provided for @fieldStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get fieldStatus;

  /// No description provided for @statusComplete.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get statusComplete;

  /// No description provided for @statusNotComplete.
  ///
  /// In en, this message translates to:
  /// **'Incomplete'**
  String get statusNotComplete;

  /// No description provided for @accelerometer.
  ///
  /// In en, this message translates to:
  /// **'Accelerometer'**
  String get accelerometer;

  /// No description provided for @gyroscope.
  ///
  /// In en, this message translates to:
  /// **'Gyroscope'**
  String get gyroscope;

  /// No description provided for @takePicture.
  ///
  /// In en, this message translates to:
  /// **'Take a Picture'**
  String get takePicture;

  /// No description provided for @camera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get camera;

  /// No description provided for @gallery.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get gallery;

  /// No description provided for @saveAsDraft.
  ///
  /// In en, this message translates to:
  /// **'Save as Draft'**
  String get saveAsDraft;

  /// No description provided for @submit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get submit;

  /// No description provided for @xyz.
  ///
  /// In en, this message translates to:
  /// **'x {x}  y {y}  z {z} {unit}'**
  String xyz(String x, String y, String z, String unit);

  /// No description provided for @tiltApprox.
  ///
  /// In en, this message translates to:
  /// **'Pitch {pitch}° · Roll {roll}° (approximate, not a survey tool)'**
  String tiltApprox(String pitch, String roll);

  /// No description provided for @holdStill.
  ///
  /// In en, this message translates to:
  /// **'Phone moved. Retake for a steadier value.'**
  String get holdStill;

  /// No description provided for @sensorUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This sensor is not available on this device.'**
  String get sensorUnavailable;

  /// No description provided for @photoTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Photo could not be reduced under 100 KB. Try another photo.'**
  String get photoTooLarge;

  /// No description provided for @photoPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Allow camera or photo access in Settings.'**
  String get photoPermissionDenied;

  /// No description provided for @required.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get required;

  /// No description provided for @savedOnDevice.
  ///
  /// In en, this message translates to:
  /// **'Saved {time}'**
  String savedOnDevice(String time);

  /// No description provided for @offlineNotice.
  ///
  /// In en, this message translates to:
  /// **'Drafts are saved locally on this device.'**
  String get offlineNotice;

  /// No description provided for @emptyOffline.
  ///
  /// In en, this message translates to:
  /// **'No drafts yet. Tap + to record an activity.'**
  String get emptyOffline;

  /// No description provided for @emptyOnline.
  ///
  /// In en, this message translates to:
  /// **'No submitted activities yet.'**
  String get emptyOnline;

  /// No description provided for @loadSamples.
  ///
  /// In en, this message translates to:
  /// **'Fill sample data'**
  String get loadSamples;

  /// No description provided for @deleteDraft.
  ///
  /// In en, this message translates to:
  /// **'Delete draft'**
  String get deleteDraft;

  /// No description provided for @deleted.
  ///
  /// In en, this message translates to:
  /// **'Draft deleted'**
  String get deleted;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @duplicateTitle.
  ///
  /// In en, this message translates to:
  /// **'Similar activity exists'**
  String get duplicateTitle;

  /// No description provided for @duplicateBody.
  ///
  /// In en, this message translates to:
  /// **'{holeId} on {date} already exists.'**
  String duplicateBody(String holeId, String date);

  /// No description provided for @openExisting.
  ///
  /// In en, this message translates to:
  /// **'Open existing'**
  String get openExisting;

  /// No description provided for @saveAnyway.
  ///
  /// In en, this message translates to:
  /// **'Save anyway'**
  String get saveAnyway;

  /// No description provided for @discardTitle.
  ///
  /// In en, this message translates to:
  /// **'Save changes?'**
  String get discardTitle;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// No description provided for @keepEditing.
  ///
  /// In en, this message translates to:
  /// **'Continue editing'**
  String get keepEditing;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get system;

  /// No description provided for @light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light;

  /// No description provided for @dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark;

  /// No description provided for @replayGuide.
  ///
  /// In en, this message translates to:
  /// **'Show guide again'**
  String get replayGuide;

  /// No description provided for @coachTabs.
  ///
  /// In en, this message translates to:
  /// **'Switch between Offline drafts and Online submitted activities.'**
  String get coachTabs;

  /// No description provided for @coachFab.
  ///
  /// In en, this message translates to:
  /// **'Tap + to record a new drilling activity.'**
  String get coachFab;

  /// No description provided for @coachSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Settings to change language, theme, or replay this guide.'**
  String get coachSettings;

  /// No description provided for @coachSensor.
  ///
  /// In en, this message translates to:
  /// **'Tap to capture accelerometer and gyroscope readings.'**
  String get coachSensor;

  /// No description provided for @coachActions.
  ///
  /// In en, this message translates to:
  /// **'Save as a draft anytime, or submit when all fields are complete.'**
  String get coachActions;

  /// No description provided for @readOnlySubmitted.
  ///
  /// In en, this message translates to:
  /// **'Submitted data cannot be edited.'**
  String get readOnlySubmitted;

  /// No description provided for @chooseLanguage.
  ///
  /// In en, this message translates to:
  /// **'Choose language'**
  String get chooseLanguage;

  /// No description provided for @welcomePrivacy.
  ///
  /// In en, this message translates to:
  /// **'Data is stored only on this phone. No account needed.'**
  String get welcomePrivacy;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @cameraRationale.
  ///
  /// In en, this message translates to:
  /// **'The camera takes a photo of the drill hole as activity evidence. Photos stay on this phone.'**
  String get cameraRationale;

  /// No description provided for @cameraBlocked.
  ///
  /// In en, this message translates to:
  /// **'Camera access is off. Turn it on in Settings to take photos.'**
  String get cameraBlocked;

  /// No description provided for @openSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get openSettings;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get errorGeneric;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @noErrorLogs.
  ///
  /// In en, this message translates to:
  /// **'No errors recorded'**
  String get noErrorLogs;

  /// No description provided for @activitiesTitle.
  ///
  /// In en, this message translates to:
  /// **'Activities'**
  String get activitiesTitle;

  /// No description provided for @badgeDraft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get badgeDraft;

  /// No description provided for @badgeSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Submitted'**
  String get badgeSubmitted;

  /// No description provided for @fieldsCompleteCount.
  ///
  /// In en, this message translates to:
  /// **'{count}/6 done'**
  String fieldsCompleteCount(int count);

  /// No description provided for @captureData.
  ///
  /// In en, this message translates to:
  /// **'Capture'**
  String get captureData;

  /// No description provided for @photoLabel.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get photoLabel;

  /// No description provided for @replacePhoto.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get replacePhoto;

  /// No description provided for @removePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removePhoto;

  /// No description provided for @sensorUnitMps2.
  ///
  /// In en, this message translates to:
  /// **'meters per second squared'**
  String get sensorUnitMps2;

  /// No description provided for @sensorUnitRadPerSec.
  ///
  /// In en, this message translates to:
  /// **'radians per second'**
  String get sensorUnitRadPerSec;

  /// No description provided for @sensorCardSemantics.
  ///
  /// In en, this message translates to:
  /// **'{title} X {x}, Y {y}, Z {z} {unit}'**
  String sensorCardSemantics(
    String title,
    String x,
    String y,
    String z,
    String unit,
  );

  /// No description provided for @infoButtonLabel.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get infoButtonLabel;

  /// No description provided for @offlineInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved on device'**
  String get offlineInfoTitle;

  /// No description provided for @offlineInfoBody.
  ///
  /// In en, this message translates to:
  /// **'Drafts are saved on this device and can still be edited. Submitted records are also saved on this device and are read-only. There is no server sync yet.'**
  String get offlineInfoBody;

  /// No description provided for @understood.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get understood;

  /// No description provided for @pickDateTitle.
  ///
  /// In en, this message translates to:
  /// **'Select date'**
  String get pickDateTitle;

  /// No description provided for @previousMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get previousMonth;

  /// No description provided for @nextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get nextMonth;

  /// No description provided for @cancelAction.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelAction;

  /// No description provided for @selectAction.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get selectAction;

  /// No description provided for @datePickerDaySelected.
  ///
  /// In en, this message translates to:
  /// **'{date}, selected'**
  String datePickerDaySelected(String date);

  /// No description provided for @statusHint.
  ///
  /// In en, this message translates to:
  /// **'Select status'**
  String get statusHint;

  /// No description provided for @holeIdHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. BH-07'**
  String get holeIdHint;

  /// No description provided for @dateHint.
  ///
  /// In en, this message translates to:
  /// **'Select date'**
  String get dateHint;

  /// No description provided for @draftSavedSnackbar.
  ///
  /// In en, this message translates to:
  /// **'Draft saved to Offline'**
  String get draftSavedSnackbar;

  /// No description provided for @submittedSnackbar.
  ///
  /// In en, this message translates to:
  /// **'Submitted. View in Online'**
  String get submittedSnackbar;

  /// No description provided for @saveDraftSemantics.
  ///
  /// In en, this message translates to:
  /// **'Save as Draft, you can finish it later'**
  String get saveDraftSemantics;

  /// No description provided for @submitSemantics.
  ///
  /// In en, this message translates to:
  /// **'Submit, record becomes read-only'**
  String get submitSemantics;

  /// No description provided for @unsavedChangesBody.
  ///
  /// In en, this message translates to:
  /// **'Unsaved data will be lost if you leave.'**
  String get unsavedChangesBody;

  /// No description provided for @unsavedNeedHoleIdBody.
  ///
  /// In en, this message translates to:
  /// **'Enter a Hole ID first to save a draft.'**
  String get unsavedNeedHoleIdBody;

  /// No description provided for @saveAsDraftAction.
  ///
  /// In en, this message translates to:
  /// **'Save as draft'**
  String get saveAsDraftAction;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loading;

  /// No description provided for @changePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get changePhoto;

  /// No description provided for @removePhotoLabel.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get removePhotoLabel;

  /// No description provided for @photoRemovedSnackbar.
  ///
  /// In en, this message translates to:
  /// **'Photo removed'**
  String get photoRemovedSnackbar;

  /// No description provided for @closeAction.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get closeAction;

  /// No description provided for @deleteDraftConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete draft {holeId}?'**
  String deleteDraftConfirmTitle(String holeId);

  /// No description provided for @deleteDraftConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This draft will be removed from this device.'**
  String get deleteDraftConfirmBody;

  /// No description provided for @deletePhotoConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove photo?'**
  String get deletePhotoConfirmTitle;

  /// No description provided for @deletePhotoConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This photo will be removed from the draft.'**
  String get deletePhotoConfirmBody;

  /// No description provided for @editAction.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editAction;

  /// No description provided for @deleteAction.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteAction;

  /// No description provided for @suggestionCaption.
  ///
  /// In en, this message translates to:
  /// **'Suggested from your last entry'**
  String get suggestionCaption;

  /// No description provided for @useSuggestionSemantics.
  ///
  /// In en, this message translates to:
  /// **'Use suggested Hole ID {holeId}'**
  String useSuggestionSemantics(String holeId);

  /// No description provided for @useSuggestion.
  ///
  /// In en, this message translates to:
  /// **'Use {holeId}'**
  String useSuggestion(String holeId);

  /// No description provided for @duplicateInlineWarning.
  ///
  /// In en, this message translates to:
  /// **'{holeId} on {date} already exists.'**
  String duplicateInlineWarning(String holeId, String date);

  /// No description provided for @viewAction.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get viewAction;

  /// No description provided for @editDraftTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit draft'**
  String get editDraftTitle;

  /// No description provided for @recordDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Record detail'**
  String get recordDetailTitle;

  /// No description provided for @submittedAtLine.
  ///
  /// In en, this message translates to:
  /// **'Submitted {dateTime}'**
  String submittedAtLine(String dateTime);

  /// No description provided for @draftEditedChipWithTime.
  ///
  /// In en, this message translates to:
  /// **'Draft · edited {dateTime}'**
  String draftEditedChipWithTime(String dateTime);

  /// No description provided for @draftChip.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get draftChip;

  /// No description provided for @scrollToBottom.
  ///
  /// In en, this message translates to:
  /// **'Scroll to bottom'**
  String get scrollToBottom;

  /// No description provided for @goToMissingField.
  ///
  /// In en, this message translates to:
  /// **'Go to the missing field'**
  String get goToMissingField;

  /// No description provided for @listCaptionDraft.
  ///
  /// In en, this message translates to:
  /// **'Drafts'**
  String get listCaptionDraft;

  /// No description provided for @listCaptionSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Submitted'**
  String get listCaptionSubmitted;

  /// No description provided for @submittedInfoBody.
  ///
  /// In en, this message translates to:
  /// **'Submitted records are saved on this device and are read-only. There is no server sync yet.'**
  String get submittedInfoBody;

  /// No description provided for @filterTitle.
  ///
  /// In en, this message translates to:
  /// **'Filter & Sort'**
  String get filterTitle;

  /// No description provided for @filterStatusSection.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get filterStatusSection;

  /// No description provided for @filterDateSection.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get filterDateSection;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get filterToday;

  /// No description provided for @filterLast7.
  ///
  /// In en, this message translates to:
  /// **'7 days'**
  String get filterLast7;

  /// No description provided for @filterLast30.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get filterLast30;

  /// No description provided for @filterPickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick date'**
  String get filterPickDate;

  /// No description provided for @filterReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get filterReset;

  /// No description provided for @filterApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get filterApply;

  /// No description provided for @filterNoResults.
  ///
  /// In en, this message translates to:
  /// **'No results'**
  String get filterNoResults;

  /// No description provided for @filterResetAction.
  ///
  /// In en, this message translates to:
  /// **'Reset filter'**
  String get filterResetAction;

  /// No description provided for @filterButtonLabel.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get filterButtonLabel;

  /// No description provided for @sensorAverageCaption.
  ///
  /// In en, this message translates to:
  /// **'Average of the last 1 second'**
  String get sensorAverageCaption;

  /// No description provided for @sensorAxesCaption.
  ///
  /// In en, this message translates to:
  /// **'Arrow: measured acceleration. At rest it points up.'**
  String get sensorAxesCaption;

  /// No description provided for @sensorGyroCaption.
  ///
  /// In en, this message translates to:
  /// **'Bars show rotation speed from -{scale} to +{scale} rad/s'**
  String sensorGyroCaption(String scale);

  /// No description provided for @sensorTiltLabel.
  ///
  /// In en, this message translates to:
  /// **'Tilt {degrees}°'**
  String sensorTiltLabel(String degrees);

  /// No description provided for @sensorTotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get sensorTotalLabel;

  /// No description provided for @sensorTotalSemantics.
  ///
  /// In en, this message translates to:
  /// **'Total {value}'**
  String sensorTotalSemantics(String value);

  /// No description provided for @emptyPhoto.
  ///
  /// In en, this message translates to:
  /// **'No photo yet'**
  String get emptyPhoto;

  /// No description provided for @emptySensor.
  ///
  /// In en, this message translates to:
  /// **'Not captured yet'**
  String get emptySensor;

  /// No description provided for @emptyStatus.
  ///
  /// In en, this message translates to:
  /// **'No status yet'**
  String get emptyStatus;

  /// No description provided for @emptyDate.
  ///
  /// In en, this message translates to:
  /// **'No date yet'**
  String get emptyDate;

  /// No description provided for @emptyHoleId.
  ///
  /// In en, this message translates to:
  /// **'No hole ID yet'**
  String get emptyHoleId;

  /// No description provided for @filterSortSection.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get filterSortSection;

  /// No description provided for @sortCompleteFirst.
  ///
  /// In en, this message translates to:
  /// **'Status: Complete'**
  String get sortCompleteFirst;

  /// No description provided for @sortNotCompleteFirst.
  ///
  /// In en, this message translates to:
  /// **'Status: Incomplete'**
  String get sortNotCompleteFirst;

  /// No description provided for @sortNewest.
  ///
  /// In en, this message translates to:
  /// **'Newest'**
  String get sortNewest;

  /// No description provided for @sortOldest.
  ///
  /// In en, this message translates to:
  /// **'Oldest'**
  String get sortOldest;

  /// No description provided for @sortHoleIdAsc.
  ///
  /// In en, this message translates to:
  /// **'Hole ID A-Z'**
  String get sortHoleIdAsc;

  /// No description provided for @progressMissing.
  ///
  /// In en, this message translates to:
  /// **'Missing: {fields}'**
  String progressMissing(String fields);

  /// No description provided for @progressAllFilled.
  ///
  /// In en, this message translates to:
  /// **'All filled'**
  String get progressAllFilled;

  /// No description provided for @progressSegmentFilled.
  ///
  /// In en, this message translates to:
  /// **'{field}, filled'**
  String progressSegmentFilled(String field);

  /// No description provided for @progressSegmentMissing.
  ///
  /// In en, this message translates to:
  /// **'{field}, not filled'**
  String progressSegmentMissing(String field);

  /// No description provided for @showAsGrid.
  ///
  /// In en, this message translates to:
  /// **'Show as grid'**
  String get showAsGrid;

  /// No description provided for @showAsList.
  ///
  /// In en, this message translates to:
  /// **'Show as list'**
  String get showAsList;

  /// No description provided for @errorLogs.
  ///
  /// In en, this message translates to:
  /// **'Error logs'**
  String get errorLogs;

  /// No description provided for @settingsTagline.
  ///
  /// In en, this message translates to:
  /// **'Offline drilling activity logger'**
  String get settingsTagline;

  /// No description provided for @settingsVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String settingsVersion(String version);

  /// No description provided for @settingsSectionAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsSectionAppearance;

  /// No description provided for @settingsSectionHelp.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get settingsSectionHelp;

  /// No description provided for @settingsSectionDeveloper.
  ///
  /// In en, this message translates to:
  /// **'Developer'**
  String get settingsSectionDeveloper;

  /// No description provided for @removeSamples.
  ///
  /// In en, this message translates to:
  /// **'Remove all sample data'**
  String get removeSamples;

  /// No description provided for @removeSamplesConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove sample data?'**
  String get removeSamplesConfirmTitle;

  /// No description provided for @removeSamplesConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Sample records will be deleted. Records you added yourself stay.'**
  String get removeSamplesConfirmBody;

  /// No description provided for @removeSamplesDone.
  ///
  /// In en, this message translates to:
  /// **'Sample data removed'**
  String get removeSamplesDone;

  /// No description provided for @groupToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get groupToday;

  /// No description provided for @groupYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get groupYesterday;

  /// No description provided for @groupLast7.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get groupLast7;

  /// No description provided for @groupLast30.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get groupLast30;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'id'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'id':
      return AppLocalizationsId();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
