// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Drillvy';

  @override
  String get tabOffline => 'Offline';

  @override
  String get tabOnline => 'Online';

  @override
  String get newActivity => 'New activity';

  @override
  String get fieldDate => 'Date';

  @override
  String get fieldHoleId => 'Hole ID';

  @override
  String get fieldStatus => 'Status';

  @override
  String get statusComplete => 'Complete';

  @override
  String get statusNotComplete => 'Incomplete';

  @override
  String get accelerometer => 'Accelerometer';

  @override
  String get gyroscope => 'Gyroscope';

  @override
  String get takePicture => 'Take a Picture';

  @override
  String get camera => 'Camera';

  @override
  String get gallery => 'Gallery';

  @override
  String get saveAsDraft => 'Save as Draft';

  @override
  String get submit => 'Submit';

  @override
  String xyz(String x, String y, String z, String unit) {
    return 'x $x  y $y  z $z $unit';
  }

  @override
  String tiltApprox(String pitch, String roll) {
    return 'Pitch $pitch° · Roll $roll° (approximate, not a survey tool)';
  }

  @override
  String get holdStill => 'Phone moved. Retake for a steadier value.';

  @override
  String get sensorUnavailable =>
      'This sensor is not available on this device.';

  @override
  String get photoTooLarge =>
      'Photo could not be reduced under 100 KB. Try another photo.';

  @override
  String get photoPermissionDenied =>
      'Allow camera or photo access in Settings.';

  @override
  String get required => 'Required';

  @override
  String savedOnDevice(String time) {
    return 'Saved $time';
  }

  @override
  String get offlineNotice => 'Drafts are saved locally on this device.';

  @override
  String get emptyOffline => 'No drafts yet. Tap + to record an activity.';

  @override
  String get emptyOnline => 'No submitted activities yet.';

  @override
  String get loadSamples => 'Fill sample data';

  @override
  String get deleteDraft => 'Delete draft';

  @override
  String get deleted => 'Draft deleted';

  @override
  String get undo => 'Undo';

  @override
  String get duplicateTitle => 'Similar activity exists';

  @override
  String duplicateBody(String holeId, String date) {
    return '$holeId on $date already exists.';
  }

  @override
  String get openExisting => 'Open existing';

  @override
  String get saveAnyway => 'Save anyway';

  @override
  String get discardTitle => 'Save changes?';

  @override
  String get discard => 'Discard';

  @override
  String get keepEditing => 'Continue editing';

  @override
  String get settings => 'Settings';

  @override
  String get navHome => 'Home';

  @override
  String get language => 'Language';

  @override
  String get theme => 'Theme';

  @override
  String get system => 'System';

  @override
  String get light => 'Light';

  @override
  String get dark => 'Dark';

  @override
  String get replayGuide => 'Show guide again';

  @override
  String get coachTabs =>
      'Switch between Offline drafts and Online submitted activities.';

  @override
  String get coachFab => 'Tap + to record a new drilling activity.';

  @override
  String get coachSettings =>
      'Open Settings to change language, theme, or replay this guide.';

  @override
  String get coachSensor =>
      'Tap to capture accelerometer and gyroscope readings.';

  @override
  String get coachActions =>
      'Save as a draft anytime, or submit when all fields are complete.';

  @override
  String get readOnlySubmitted => 'Submitted data cannot be edited.';

  @override
  String get chooseLanguage => 'Choose language';

  @override
  String get welcomePrivacy =>
      'Data is stored only on this phone. No account needed.';

  @override
  String get continueLabel => 'Continue';

  @override
  String get cameraRationale =>
      'The camera takes a photo of the drill hole as activity evidence. Photos stay on this phone.';

  @override
  String get cameraBlocked =>
      'Camera access is off. Turn it on in Settings to take photos.';

  @override
  String get openSettings => 'Open Settings';

  @override
  String get errorGeneric => 'Something went wrong. Try again.';

  @override
  String get retry => 'Retry';

  @override
  String get noErrorLogs => 'No errors recorded';

  @override
  String get activitiesTitle => 'Activities';

  @override
  String get badgeDraft => 'Draft';

  @override
  String get badgeSubmitted => 'Submitted';

  @override
  String fieldsCompleteCount(int count) {
    return '$count/6 done';
  }

  @override
  String get captureData => 'Capture';

  @override
  String get photoLabel => 'Photo';

  @override
  String get replacePhoto => 'Replace';

  @override
  String get removePhoto => 'Remove';

  @override
  String get sensorUnitMps2 => 'meters per second squared';

  @override
  String get sensorUnitRadPerSec => 'radians per second';

  @override
  String sensorCardSemantics(
    String title,
    String x,
    String y,
    String z,
    String unit,
  ) {
    return '$title X $x, Y $y, Z $z $unit';
  }

  @override
  String get infoButtonLabel => 'Info';

  @override
  String get offlineInfoTitle => 'Saved on device';

  @override
  String get offlineInfoBody =>
      'Drafts are saved on this device and can still be edited. Submitted records are also saved on this device and are read-only. There is no server sync yet.';

  @override
  String get understood => 'Got it';

  @override
  String get pickDateTitle => 'Select date';

  @override
  String get previousMonth => 'Previous month';

  @override
  String get nextMonth => 'Next month';

  @override
  String get cancelAction => 'Cancel';

  @override
  String get selectAction => 'Select';

  @override
  String datePickerDaySelected(String date) {
    return '$date, selected';
  }

  @override
  String get statusHint => 'Select status';

  @override
  String get holeIdHint => 'e.g. BH-07';

  @override
  String get dateHint => 'Select date';

  @override
  String get draftSavedSnackbar => 'Draft saved to Offline';

  @override
  String get submittedSnackbar => 'Submitted. View in Online';

  @override
  String get saveDraftSemantics => 'Save as Draft, you can finish it later';

  @override
  String get submitSemantics => 'Submit, record becomes read-only';

  @override
  String get unsavedChangesBody => 'Unsaved data will be lost if you leave.';

  @override
  String get unsavedNeedHoleIdBody => 'Enter a Hole ID first to save a draft.';

  @override
  String get saveAsDraftAction => 'Save as draft';

  @override
  String get loading => 'Loading';

  @override
  String get changePhoto => 'Change photo';

  @override
  String get removePhotoLabel => 'Remove photo';

  @override
  String get photoRemovedSnackbar => 'Photo removed';

  @override
  String get closeAction => 'Close';

  @override
  String deleteDraftConfirmTitle(String holeId) {
    return 'Delete draft $holeId?';
  }

  @override
  String get deleteDraftConfirmBody =>
      'This draft will be removed from this device.';

  @override
  String get deletePhotoConfirmTitle => 'Remove photo?';

  @override
  String get deletePhotoConfirmBody =>
      'This photo will be removed from the draft.';

  @override
  String get editAction => 'Edit';

  @override
  String get deleteAction => 'Delete';

  @override
  String get suggestionCaption => 'Suggested from your last entry';

  @override
  String useSuggestionSemantics(String holeId) {
    return 'Use suggested Hole ID $holeId';
  }

  @override
  String useSuggestion(String holeId) {
    return 'Use $holeId';
  }

  @override
  String duplicateInlineWarning(String holeId, String date) {
    return '$holeId on $date already exists.';
  }

  @override
  String get viewAction => 'View';

  @override
  String get editDraftTitle => 'Edit draft';

  @override
  String get recordDetailTitle => 'Record detail';

  @override
  String submittedAtLine(String dateTime) {
    return 'Submitted $dateTime';
  }

  @override
  String draftEditedChipWithTime(String dateTime) {
    return 'Draft · edited $dateTime';
  }

  @override
  String get draftChip => 'Draft';

  @override
  String get scrollToBottom => 'Scroll to bottom';

  @override
  String get goToMissingField => 'Go to the missing field';

  @override
  String get listCaptionDraft => 'Drafts';

  @override
  String get listCaptionSubmitted => 'Submitted';

  @override
  String get submittedInfoBody =>
      'Submitted records are saved on this device and are read-only. There is no server sync yet.';

  @override
  String get filterTitle => 'Filter & Sort';

  @override
  String get filterStatusSection => 'Status';

  @override
  String get filterDateSection => 'Date';

  @override
  String get filterAll => 'All';

  @override
  String get filterToday => 'Today';

  @override
  String get filterLast7 => '7 days';

  @override
  String get filterLast30 => '30 days';

  @override
  String get filterPickDate => 'Pick date';

  @override
  String get filterReset => 'Reset';

  @override
  String get filterApply => 'Apply';

  @override
  String get filterNoResults => 'No results';

  @override
  String get filterResetAction => 'Reset filter';

  @override
  String get filterButtonLabel => 'Filter';

  @override
  String get sensorAverageCaption => 'Average of the last 1 second';

  @override
  String get sensorAxesCaption =>
      'Arrow: measured acceleration. At rest it points up.';

  @override
  String sensorGyroCaption(String scale) {
    return 'Bars show rotation speed from -$scale to +$scale rad/s';
  }

  @override
  String sensorTiltLabel(String degrees) {
    return 'Tilt $degrees°';
  }

  @override
  String get sensorTotalLabel => 'Total';

  @override
  String sensorTotalSemantics(String value) {
    return 'Total $value';
  }

  @override
  String get emptyPhoto => 'No photo yet';

  @override
  String get emptySensor => 'Not captured yet';

  @override
  String get emptyStatus => 'No status yet';

  @override
  String get emptyDate => 'No date yet';

  @override
  String get emptyHoleId => 'No hole ID yet';

  @override
  String get filterSortSection => 'Sort';

  @override
  String get sortCompleteFirst => 'Status: Complete';

  @override
  String get sortNotCompleteFirst => 'Status: Incomplete';

  @override
  String get sortNewest => 'Newest';

  @override
  String get sortOldest => 'Oldest';

  @override
  String get sortHoleIdAsc => 'Hole ID A-Z';

  @override
  String progressMissing(String fields) {
    return 'Missing: $fields';
  }

  @override
  String get progressAllFilled => 'All filled';

  @override
  String progressSegmentFilled(String field) {
    return '$field, filled';
  }

  @override
  String progressSegmentMissing(String field) {
    return '$field, not filled';
  }

  @override
  String get showAsGrid => 'Show as grid';

  @override
  String get showAsList => 'Show as list';

  @override
  String get errorLogs => 'Error logs';

  @override
  String get settingsTagline => 'Offline drilling activity logger';

  @override
  String settingsVersion(String version) {
    return 'Version $version';
  }

  @override
  String get settingsSectionAppearance => 'Appearance';

  @override
  String get settingsSectionHelp => 'Help';

  @override
  String get settingsSectionDeveloper => 'Developer';

  @override
  String get removeSamples => 'Remove all sample data';

  @override
  String get removeSamplesConfirmTitle => 'Remove sample data?';

  @override
  String get removeSamplesConfirmBody =>
      'Sample records will be deleted. Records you added yourself stay.';

  @override
  String get removeSamplesDone => 'Sample data removed';

  @override
  String get groupToday => 'Today';

  @override
  String get groupYesterday => 'Yesterday';

  @override
  String get groupLast7 => 'Last 7 days';

  @override
  String get groupLast30 => 'Last 30 days';
}
