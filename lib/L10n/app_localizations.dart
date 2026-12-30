import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_vi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'L10n/app_localizations.dart';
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

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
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
    Locale('vi'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'OnTrain'**
  String get appTitle;

  /// No description provided for @commonBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get commonBack;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get commonConfirm;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// No description provided for @commonPersonalTrainer.
  ///
  /// In en, this message translates to:
  /// **'Personal Trainer'**
  String get commonPersonalTrainer;

  /// No description provided for @commonUnknownError.
  ///
  /// In en, this message translates to:
  /// **'Unknown error'**
  String get commonUnknownError;

  /// No description provided for @commonPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get commonPasswordLabel;

  /// No description provided for @commonPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get commonPasswordHint;

  /// No description provided for @commonEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get commonEmailLabel;

  /// No description provided for @commonDateOfBirthLabel.
  ///
  /// In en, this message translates to:
  /// **'Date of Birth'**
  String get commonDateOfBirthLabel;

  /// Amount formatted in Vietnamese dong.
  ///
  /// In en, this message translates to:
  /// **'{amount} VND'**
  String vndAmount(String amount);

  /// Age label such as '25 years'.
  ///
  /// In en, this message translates to:
  /// **'{years} years'**
  String yearsCount(String years);

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navFindPt.
  ///
  /// In en, this message translates to:
  /// **'Find PT'**
  String get navFindPt;

  /// No description provided for @navSessions.
  ///
  /// In en, this message translates to:
  /// **'Sessions'**
  String get navSessions;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @homeGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hi, WelcomeBack'**
  String get homeGreeting;

  /// No description provided for @homeLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get homeLoading;

  /// No description provided for @homeCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get homeCategory;

  /// No description provided for @homeCategoryFavorite.
  ///
  /// In en, this message translates to:
  /// **'Favorite'**
  String get homeCategoryFavorite;

  /// No description provided for @homeCategoryPt.
  ///
  /// In en, this message translates to:
  /// **'PT'**
  String get homeCategoryPt;

  /// No description provided for @homeCategoryGym.
  ///
  /// In en, this message translates to:
  /// **'GYM'**
  String get homeCategoryGym;

  /// No description provided for @homeCategorySpecialties.
  ///
  /// In en, this message translates to:
  /// **'Specialties'**
  String get homeCategorySpecialties;

  /// No description provided for @homeCategoryRecords.
  ///
  /// In en, this message translates to:
  /// **'Records'**
  String get homeCategoryRecords;

  /// No description provided for @homeCalendarEmpty.
  ///
  /// In en, this message translates to:
  /// **'No sessions on this day'**
  String get homeCalendarEmpty;

  /// No description provided for @homeCalendarError.
  ///
  /// In en, this message translates to:
  /// **'Could not load sessions'**
  String get homeCalendarError;

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// No description provided for @notificationsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTooltip;

  /// Bell tooltip with the unread notification count.
  ///
  /// In en, this message translates to:
  /// **'Notifications, {count} unread'**
  String notificationsTooltipUnread(String count);

  /// No description provided for @configNoCredentialsTitle.
  ///
  /// In en, this message translates to:
  /// **'Supabase is not configured'**
  String get configNoCredentialsTitle;

  /// No description provided for @configNoCredentialsBody.
  ///
  /// In en, this message translates to:
  /// **'This build has no Supabase credentials, so the app cannot sign in.'**
  String get configNoCredentialsBody;

  /// No description provided for @configReadAtBuildBody.
  ///
  /// In en, this message translates to:
  /// **'They are read at build time. No project URL or key is stored in the repository.'**
  String get configReadAtBuildBody;

  /// No description provided for @configMissingValues.
  ///
  /// In en, this message translates to:
  /// **'Missing build values'**
  String get configMissingValues;

  /// No description provided for @configFixIt.
  ///
  /// In en, this message translates to:
  /// **'Fix it'**
  String get configFixIt;

  /// No description provided for @configStep1Title.
  ///
  /// In en, this message translates to:
  /// **'Copy the template and fill in your project values.'**
  String get configStep1Title;

  /// No description provided for @configStep2Title.
  ///
  /// In en, this message translates to:
  /// **'Run the app with that file.'**
  String get configStep2Title;

  /// No description provided for @configNote.
  ///
  /// In en, this message translates to:
  /// **'For CI or one-off builds you can pass the values directly: --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...'**
  String get configNote;

  /// No description provided for @signInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get signInTitle;

  /// No description provided for @signInWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get signInWelcome;

  /// No description provided for @signInEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'EMAIL'**
  String get signInEmailLabel;

  /// No description provided for @signInEmailHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your email'**
  String get signInEmailHint;

  /// No description provided for @signInNoAccount.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account? '**
  String get signInNoAccount;

  /// No description provided for @signInSignUpLink.
  ///
  /// In en, this message translates to:
  /// **'Sign Up'**
  String get signInSignUpLink;

  /// No description provided for @signInSuccess.
  ///
  /// In en, this message translates to:
  /// **'Signed in successfully!'**
  String get signInSuccess;

  /// No description provided for @signInFailed.
  ///
  /// In en, this message translates to:
  /// **'Sign in failed'**
  String get signInFailed;

  /// No description provided for @signInOrWith.
  ///
  /// In en, this message translates to:
  /// **'or sign in with'**
  String get signInOrWith;

  /// No description provided for @signInWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get signInWithGoogle;

  /// No description provided for @signInGoogleFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open Google sign-in'**
  String get signInGoogleFailed;

  /// No description provided for @signUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign up'**
  String get signUpTitle;

  /// No description provided for @signUpNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Enter your name'**
  String get signUpNameLabel;

  /// No description provided for @signUpNameHint.
  ///
  /// In en, this message translates to:
  /// **'your name'**
  String get signUpNameHint;

  /// No description provided for @signUpEmailHint.
  ///
  /// In en, this message translates to:
  /// **'your email'**
  String get signUpEmailHint;

  /// No description provided for @signUpAccountTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Account Type'**
  String get signUpAccountTypeLabel;

  /// No description provided for @signUpSelectRoleHint.
  ///
  /// In en, this message translates to:
  /// **'Select role'**
  String get signUpSelectRoleHint;

  /// No description provided for @signUpButton.
  ///
  /// In en, this message translates to:
  /// **'Sign Up'**
  String get signUpButton;

  /// No description provided for @signUpOrWith.
  ///
  /// In en, this message translates to:
  /// **'or sign up with'**
  String get signUpOrWith;

  /// No description provided for @signUpHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? '**
  String get signUpHaveAccount;

  /// No description provided for @signUpLogInLink.
  ///
  /// In en, this message translates to:
  /// **'Log In'**
  String get signUpLogInLink;

  /// No description provided for @signUpMissingInfo.
  ///
  /// In en, this message translates to:
  /// **'Please fill in all fields and choose an account type'**
  String get signUpMissingInfo;

  /// No description provided for @signUpSuccess.
  ///
  /// In en, this message translates to:
  /// **'Signed up successfully!'**
  String get signUpSuccess;

  /// Snackbar shown when registration fails.
  ///
  /// In en, this message translates to:
  /// **'Sign up failed: {error}'**
  String signUpFailed(String error);

  /// No description provided for @signUpWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Sign up with Google'**
  String get signUpWithGoogle;

  /// No description provided for @signUpGoogleFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open Google sign-up'**
  String get signUpGoogleFailed;

  /// No description provided for @ptListTitle.
  ///
  /// In en, this message translates to:
  /// **'Personal Trainer'**
  String get ptListTitle;

  /// No description provided for @ptListSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Seach ....'**
  String get ptListSearchHint;

  /// No description provided for @filtersTooltip.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filtersTooltip;

  /// Active specialty filter chip.
  ///
  /// In en, this message translates to:
  /// **'Specialty: {specialty}'**
  String specialtyChip(String specialty);

  /// No description provided for @clearSpecialtyTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear specialty filter'**
  String get clearSpecialtyTooltip;

  /// No description provided for @clearFiltersTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFiltersTooltip;

  /// No description provided for @paginationPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get paginationPrevious;

  /// Current page number in the trainer list pagination.
  ///
  /// In en, this message translates to:
  /// **'Page {page}'**
  String paginationPage(String page);

  /// No description provided for @paginationNext.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get paginationNext;

  /// No description provided for @ptListErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load trainers'**
  String get ptListErrorTitle;

  /// No description provided for @ptListErrorFallback.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get ptListErrorFallback;

  /// No description provided for @ptListTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get ptListTryAgain;

  /// No description provided for @ptListEmptyFiltered.
  ///
  /// In en, this message translates to:
  /// **'No trainers match these filters'**
  String get ptListEmptyFiltered;

  /// No description provided for @ptListEmpty.
  ///
  /// In en, this message translates to:
  /// **'No trainers available yet'**
  String get ptListEmpty;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;

  /// No description provided for @favoritesTitle.
  ///
  /// In en, this message translates to:
  /// **'Favorite Trainers'**
  String get favoritesTitle;

  /// No description provided for @favoritesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No favorite trainers yet'**
  String get favoritesEmptyTitle;

  /// No description provided for @favoritesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Tap the heart on a trainer to save them here.'**
  String get favoritesEmptyBody;

  /// No description provided for @favoritesBrowse.
  ///
  /// In en, this message translates to:
  /// **'Browse trainers'**
  String get favoritesBrowse;

  /// No description provided for @favoritesErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load favorites'**
  String get favoritesErrorTitle;

  /// No description provided for @favoritesErrorFallback.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get favoritesErrorFallback;

  /// No description provided for @favoritesTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get favoritesTryAgain;

  /// No description provided for @favoritesRemoveTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get favoritesRemoveTooltip;

  /// No description provided for @filtersTitle.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filtersTitle;

  /// No description provided for @filtersReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get filtersReset;

  /// No description provided for @filtersGender.
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get filtersGender;

  /// No description provided for @genderMale.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get genderMale;

  /// No description provided for @genderFemale.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get genderFemale;

  /// No description provided for @genderOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get genderOther;

  /// No description provided for @genderPreferNotToSay.
  ///
  /// In en, this message translates to:
  /// **'Prefer not to say'**
  String get genderPreferNotToSay;

  /// No description provided for @filtersTopRated.
  ///
  /// In en, this message translates to:
  /// **'Top rated (4.5 stars and up)'**
  String get filtersTopRated;

  /// No description provided for @filtersExperience.
  ///
  /// In en, this message translates to:
  /// **'Work experience'**
  String get filtersExperience;

  /// No description provided for @experienceJunior.
  ///
  /// In en, this message translates to:
  /// **'1-5 years'**
  String get experienceJunior;

  /// No description provided for @experienceMid.
  ///
  /// In en, this message translates to:
  /// **'6-9 years'**
  String get experienceMid;

  /// No description provided for @experienceSenior.
  ///
  /// In en, this message translates to:
  /// **'10+ years'**
  String get experienceSenior;

  /// No description provided for @filtersAge.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get filtersAge;

  /// No description provided for @filtersAgeHint.
  ///
  /// In en, this message translates to:
  /// **'Turn on to filter by age.'**
  String get filtersAgeHint;

  /// No description provided for @filtersApply.
  ///
  /// In en, this message translates to:
  /// **'Apply Filters'**
  String get filtersApply;

  /// Age range shown in the active filter summary.
  ///
  /// In en, this message translates to:
  /// **'{min}-{max} yrs'**
  String filterSummaryYearsRange(String min, String max);

  /// Minimum age shown in the active filter summary.
  ///
  /// In en, this message translates to:
  /// **'{min}+ yrs'**
  String filterSummaryYearsMin(String min);

  /// Maximum age shown in the active filter summary.
  ///
  /// In en, this message translates to:
  /// **'Up to {max} yrs'**
  String filterSummaryYearsMax(String max);

  /// No description provided for @filterSummaryTopRated.
  ///
  /// In en, this message translates to:
  /// **'Top rated'**
  String get filterSummaryTopRated;

  /// No description provided for @sessionsTitle.
  ///
  /// In en, this message translates to:
  /// **'All Appointment'**
  String get sessionsTitle;

  /// No description provided for @disputesTitle.
  ///
  /// In en, this message translates to:
  /// **'Disputes'**
  String get disputesTitle;

  /// No description provided for @sessionsCompletedTab.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get sessionsCompletedTab;

  /// No description provided for @sessionsUpcomingTab.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get sessionsUpcomingTab;

  /// No description provided for @sessionsCancelledTab.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get sessionsCancelledTab;

  /// No description provided for @sessionsEmptyCompleted.
  ///
  /// In en, this message translates to:
  /// **'No completed sessions yet'**
  String get sessionsEmptyCompleted;

  /// No description provided for @sessionsEmptyUpcoming.
  ///
  /// In en, this message translates to:
  /// **'No upcoming sessions'**
  String get sessionsEmptyUpcoming;

  /// No description provided for @sessionsEmptyCancelled.
  ///
  /// In en, this message translates to:
  /// **'No cancelled sessions'**
  String get sessionsEmptyCancelled;

  /// Trainer name label on a session card.
  ///
  /// In en, this message translates to:
  /// **'PT. {name}'**
  String sessionPtPrefix(String name);

  /// Client name label on a session card shown to a trainer.
  ///
  /// In en, this message translates to:
  /// **'Client: {name}'**
  String sessionClientPrefix(String name);

  /// No description provided for @sessionRebook.
  ///
  /// In en, this message translates to:
  /// **'ReBook'**
  String get sessionRebook;

  /// No description provided for @sessionReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get sessionReview;

  /// No description provided for @sessionDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get sessionDetails;

  /// No description provided for @sessionAddReview.
  ///
  /// In en, this message translates to:
  /// **'Add Review'**
  String get sessionAddReview;

  /// No description provided for @bookingConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm booking'**
  String get bookingConfirmTitle;

  /// Booking confirmation dialog body.
  ///
  /// In en, this message translates to:
  /// **'Book {start} - {end} with {package} ({price} VND) on {date}?'**
  String bookingConfirmMessage(
    String start,
    String end,
    String package,
    String price,
    String date,
  );

  /// No description provided for @bookingThisPackage.
  ///
  /// In en, this message translates to:
  /// **'this package'**
  String get bookingThisPackage;

  /// Snackbar shown after a successful booking.
  ///
  /// In en, this message translates to:
  /// **'Session booked for {time}'**
  String bookingSuccessSnack(String time);

  /// Snackbar shown when booking fails.
  ///
  /// In en, this message translates to:
  /// **'Booking failed: {error}'**
  String bookingFailedSnack(String error);

  /// No description provided for @bookingSlotsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No available slots for this day'**
  String get bookingSlotsEmpty;

  /// No description provided for @bookingGeneralPackage.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get bookingGeneralPackage;

  /// Session duration on a booking slot.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String bookingDurationMinutes(String minutes);

  /// No description provided for @bookingBooked.
  ///
  /// In en, this message translates to:
  /// **'Booked'**
  String get bookingBooked;

  /// No description provided for @cancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel appointment'**
  String get cancelTitle;

  /// No description provided for @cancelSelectReason.
  ///
  /// In en, this message translates to:
  /// **'Please select a reason'**
  String get cancelSelectReason;

  /// Cancellation fee amount.
  ///
  /// In en, this message translates to:
  /// **'Fee: {amount} VND'**
  String cancelFee(String amount);

  /// No description provided for @cancelNoFee.
  ///
  /// In en, this message translates to:
  /// **'No fee'**
  String get cancelNoFee;

  /// Refund amount after cancellation.
  ///
  /// In en, this message translates to:
  /// **'Refund: {amount} VND'**
  String cancelRefund(String amount);

  /// No description provided for @cancelNoRefund.
  ///
  /// In en, this message translates to:
  /// **'No refund'**
  String get cancelNoRefund;

  /// Snackbar confirming a cancellation with fee and refund.
  ///
  /// In en, this message translates to:
  /// **'Booking cancelled. {fee}. {refund}'**
  String cancelSuccessSnack(String fee, String refund);

  /// No description provided for @cancelFailed.
  ///
  /// In en, this message translates to:
  /// **'Cancellation failed'**
  String get cancelFailed;

  /// No description provided for @cancelPrompt.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to cancel this appointment?'**
  String get cancelPrompt;

  /// No description provided for @cancelOkSoon.
  ///
  /// In en, this message translates to:
  /// **'It is ok to cancel if you announce soon enough'**
  String get cancelOkSoon;

  /// No description provided for @cancelCustomHint.
  ///
  /// In en, this message translates to:
  /// **'Enter additional reason (optional)...'**
  String get cancelCustomHint;

  /// No description provided for @cancelSubmit.
  ///
  /// In en, this message translates to:
  /// **'Cancel Appointment'**
  String get cancelSubmit;

  /// No description provided for @cancelPolicyTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancellation Policy'**
  String get cancelPolicyTitle;

  /// No description provided for @cancelPolicyDetails.
  ///
  /// In en, this message translates to:
  /// **'• Free cancellation: > 24 hours before session\n• Late cancellation (≤ 24h): 50% fee\n• No-show: 100% fee (no refund)\n• Admin cancellation: No fee'**
  String get cancelPolicyDetails;

  /// No description provided for @cancelReasonRescheduling.
  ///
  /// In en, this message translates to:
  /// **'Reschedule'**
  String get cancelReasonRescheduling;

  /// No description provided for @cancelReasonUnexpectedWork.
  ///
  /// In en, this message translates to:
  /// **'Unexpected work'**
  String get cancelReasonUnexpectedWork;

  /// No description provided for @cancelReasonWeather.
  ///
  /// In en, this message translates to:
  /// **'Bad weather'**
  String get cancelReasonWeather;

  /// No description provided for @cancelReasonOthers.
  ///
  /// In en, this message translates to:
  /// **'Other reason'**
  String get cancelReasonOthers;

  /// No description provided for @disputesError.
  ///
  /// In en, this message translates to:
  /// **'Error loading disputes'**
  String get disputesError;

  /// No description provided for @disputesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No disputes yet'**
  String get disputesEmpty;

  /// Short booking reference on a dispute tile.
  ///
  /// In en, this message translates to:
  /// **'Booking: {id}...'**
  String disputeBookingRef(String id);

  /// Date the dispute was raised.
  ///
  /// In en, this message translates to:
  /// **'Raised: {date}'**
  String disputeRaised(String date);

  /// No description provided for @disputeUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get disputeUnknown;

  /// No description provided for @disputeReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Reason:'**
  String get disputeReasonLabel;

  /// No description provided for @disputeResolutionLabel.
  ///
  /// In en, this message translates to:
  /// **'Resolution:'**
  String get disputeResolutionLabel;

  /// Resolution timestamp of a dispute.
  ///
  /// In en, this message translates to:
  /// **'Resolved: {date}'**
  String disputeResolved(String date);

  /// Name of the user who resolved a dispute.
  ///
  /// In en, this message translates to:
  /// **'Resolved by: {name}'**
  String disputeResolvedBy(String name);

  /// No description provided for @disputeStatusOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get disputeStatusOpen;

  /// No description provided for @disputeStatusResolvedClient.
  ///
  /// In en, this message translates to:
  /// **'Resolved (Client)'**
  String get disputeStatusResolvedClient;

  /// No description provided for @disputeStatusResolvedPt.
  ///
  /// In en, this message translates to:
  /// **'Resolved (PT)'**
  String get disputeStatusResolvedPt;

  /// No description provided for @disputeStatusResolvedSplit.
  ///
  /// In en, this message translates to:
  /// **'Resolved (Split)'**
  String get disputeStatusResolvedSplit;

  /// No description provided for @disputeStatusRefunded.
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get disputeStatusRefunded;

  /// No description provided for @notificationsMarkAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get notificationsMarkAllRead;

  /// No description provided for @notificationsError.
  ///
  /// In en, this message translates to:
  /// **'Error loading notifications'**
  String get notificationsError;

  /// No description provided for @notificationsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet'**
  String get notificationsEmpty;

  /// No description provided for @notificationsBookingUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This booking is no longer available.'**
  String get notificationsBookingUnavailable;

  /// No description provided for @ptcvFocusLabel.
  ///
  /// In en, this message translates to:
  /// **'Focus : '**
  String get ptcvFocusLabel;

  /// No description provided for @ptcvBooking.
  ///
  /// In en, this message translates to:
  /// **'Booking'**
  String get ptcvBooking;

  /// No description provided for @reviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get reviewTitle;

  /// No description provided for @reviewHeading.
  ///
  /// In en, this message translates to:
  /// **'Review Your Personal Trainer'**
  String get reviewHeading;

  /// No description provided for @reviewSelectRating.
  ///
  /// In en, this message translates to:
  /// **'Please select a rating'**
  String get reviewSelectRating;

  /// No description provided for @reviewFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to submit review'**
  String get reviewFailed;

  /// No description provided for @reviewThankYouTitle.
  ///
  /// In en, this message translates to:
  /// **'Thank You!'**
  String get reviewThankYouTitle;

  /// No description provided for @reviewThankYouBody.
  ///
  /// In en, this message translates to:
  /// **'Your review has been submitted successfully.'**
  String get reviewThankYouBody;

  /// No description provided for @reviewOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get reviewOk;

  /// No description provided for @reviewSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit Review'**
  String get reviewSubmit;

  /// No description provided for @reviewCommentHint.
  ///
  /// In en, this message translates to:
  /// **'Write your review here (optional)...'**
  String get reviewCommentHint;

  /// No description provided for @yourSessionTitle.
  ///
  /// In en, this message translates to:
  /// **'Booking Details'**
  String get yourSessionTitle;

  /// Focus note shown when a booking has no notes.
  ///
  /// In en, this message translates to:
  /// **'Focus : {notes}'**
  String yourSessionFocus(String notes);

  /// No description provided for @yourSessionBookingFor.
  ///
  /// In en, this message translates to:
  /// **'Booking for'**
  String get yourSessionBookingFor;

  /// No description provided for @yourSessionAnotherPerson.
  ///
  /// In en, this message translates to:
  /// **'another person'**
  String get yourSessionAnotherPerson;

  /// No description provided for @yourSessionPayment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get yourSessionPayment;

  /// No description provided for @yourSessionCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get yourSessionCancel;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @profileMyEarnings.
  ///
  /// In en, this message translates to:
  /// **'My Earnings'**
  String get profileMyEarnings;

  /// No description provided for @profileFavorite.
  ///
  /// In en, this message translates to:
  /// **'Favorite'**
  String get profileFavorite;

  /// No description provided for @profilePayment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get profilePayment;

  /// No description provided for @profilePrivate.
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get profilePrivate;

  /// No description provided for @profileSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get profileSettings;

  /// No description provided for @profileHelps.
  ///
  /// In en, this message translates to:
  /// **'Helps'**
  String get profileHelps;

  /// No description provided for @profileLogOut.
  ///
  /// In en, this message translates to:
  /// **'Log Out'**
  String get profileLogOut;

  /// No description provided for @updateFullName.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get updateFullName;

  /// No description provided for @updatePhoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Phone Number'**
  String get updatePhoneNumber;

  /// No description provided for @profileEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Profile'**
  String get profileEditTitle;

  /// No description provided for @profileEditTooltip.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get profileEditTooltip;

  /// No description provided for @profileUnknownUser.
  ///
  /// In en, this message translates to:
  /// **'OnTrain user'**
  String get profileUnknownUser;

  /// No description provided for @profilePhoneNotSet.
  ///
  /// In en, this message translates to:
  /// **'Phone not set'**
  String get profilePhoneNotSet;

  /// No description provided for @profileDateNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get profileDateNotSet;

  /// No description provided for @profileSave.
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get profileSave;

  /// No description provided for @profileSaveField.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get profileSaveField;

  /// No description provided for @profileSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile updated'**
  String get profileSaved;

  /// No description provided for @profileNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter your full name'**
  String get profileNameRequired;

  /// No description provided for @profileGenderLabel.
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get profileGenderLabel;

  /// No description provided for @profileGenderUnset.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get profileGenderUnset;

  /// No description provided for @profileChangeAvatar.
  ///
  /// In en, this message translates to:
  /// **'Change profile picture'**
  String get profileChangeAvatar;

  /// No description provided for @avatarUploaded.
  ///
  /// In en, this message translates to:
  /// **'Profile picture updated'**
  String get avatarUploaded;

  /// No description provided for @avatarUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update profile picture'**
  String get avatarUploadFailed;

  /// No description provided for @specialtiesTitle.
  ///
  /// In en, this message translates to:
  /// **'Specialties'**
  String get specialtiesTitle;

  /// No description provided for @specialtiesSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search specialties...'**
  String get specialtiesSearchHint;

  /// No description provided for @specialtiesBrowse.
  ///
  /// In en, this message translates to:
  /// **'Browse Categories'**
  String get specialtiesBrowse;

  /// No description provided for @specialtiesBackHome.
  ///
  /// In en, this message translates to:
  /// **'Back to Home'**
  String get specialtiesBackHome;

  /// No description provided for @specialtyWeightLossTitle.
  ///
  /// In en, this message translates to:
  /// **'Weight Loss'**
  String get specialtyWeightLossTitle;

  /// No description provided for @specialtyWeightLossDesc.
  ///
  /// In en, this message translates to:
  /// **'Programs focused on fat burning and healthy weight reduction.'**
  String get specialtyWeightLossDesc;

  /// No description provided for @specialtyBodybuildingTitle.
  ///
  /// In en, this message translates to:
  /// **'Bodybuilding'**
  String get specialtyBodybuildingTitle;

  /// No description provided for @specialtyBodybuildingDesc.
  ///
  /// In en, this message translates to:
  /// **'Muscle hypertrophy and strength training for peak physique.'**
  String get specialtyBodybuildingDesc;

  /// No description provided for @specialtyYogaTitle.
  ///
  /// In en, this message translates to:
  /// **'Yoga & Flexibility'**
  String get specialtyYogaTitle;

  /// No description provided for @specialtyYogaDesc.
  ///
  /// In en, this message translates to:
  /// **'Enhance your range of motion and find inner peace.'**
  String get specialtyYogaDesc;

  /// No description provided for @specialtyCardioTitle.
  ///
  /// In en, this message translates to:
  /// **'Cardio & HIIT'**
  String get specialtyCardioTitle;

  /// No description provided for @specialtyCardioDesc.
  ///
  /// In en, this message translates to:
  /// **'High-intensity interval training to boost heart health.'**
  String get specialtyCardioDesc;

  /// No description provided for @specialtyNutritionTitle.
  ///
  /// In en, this message translates to:
  /// **'Nutrition Coaching'**
  String get specialtyNutritionTitle;

  /// No description provided for @specialtyNutritionDesc.
  ///
  /// In en, this message translates to:
  /// **'Personalized meal plans and dietary guidance.'**
  String get specialtyNutritionDesc;

  /// No description provided for @specialtyRehabTitle.
  ///
  /// In en, this message translates to:
  /// **'Rehabilitation'**
  String get specialtyRehabTitle;

  /// No description provided for @specialtyRehabDesc.
  ///
  /// In en, this message translates to:
  /// **'Recover from injuries with specialized corrective exercises.'**
  String get specialtyRehabDesc;

  /// No description provided for @earningsTitle.
  ///
  /// In en, this message translates to:
  /// **'Earnings'**
  String get earningsTitle;

  /// No description provided for @earningsAvailableBalance.
  ///
  /// In en, this message translates to:
  /// **'Available Balance'**
  String get earningsAvailableBalance;

  /// No description provided for @earningsPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get earningsPending;

  /// No description provided for @earningsPaidOut.
  ///
  /// In en, this message translates to:
  /// **'Paid Out'**
  String get earningsPaidOut;

  /// No description provided for @earningsRequestPayout.
  ///
  /// In en, this message translates to:
  /// **'Request Payout'**
  String get earningsRequestPayout;

  /// Hint shown when the available balance is below the payout minimum.
  ///
  /// In en, this message translates to:
  /// **'Minimum payout: {min} VND. Your available balance: {available} VND'**
  String earningsMinimumHint(String min, String available);

  /// No description provided for @earningsHistory.
  ///
  /// In en, this message translates to:
  /// **'Earnings History'**
  String get earningsHistory;

  /// No description provided for @earningsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No earnings yet'**
  String get earningsEmpty;

  /// No description provided for @payoutHistory.
  ///
  /// In en, this message translates to:
  /// **'Payout History'**
  String get payoutHistory;

  /// No description provided for @payoutsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No payouts requested yet'**
  String get payoutsEmpty;

  /// No description provided for @earningsError.
  ///
  /// In en, this message translates to:
  /// **'Error loading earnings'**
  String get earningsError;

  /// Short booking reference on an earnings tile.
  ///
  /// In en, this message translates to:
  /// **'Booking: {id}...'**
  String earningsBookingRef(String id);

  /// Gross earning amount.
  ///
  /// In en, this message translates to:
  /// **'Gross: {amount} VND'**
  String earningsGross(String amount);

  /// Net earning amount.
  ///
  /// In en, this message translates to:
  /// **'Net: {amount} VND'**
  String earningsNet(String amount);

  /// Date a payout was requested.
  ///
  /// In en, this message translates to:
  /// **'Requested: {date}'**
  String payoutRequested(String date);

  /// Date a payout was processed.
  ///
  /// In en, this message translates to:
  /// **'Processed: {date}'**
  String payoutProcessed(String date);

  /// Failure reason on a payout tile.
  ///
  /// In en, this message translates to:
  /// **'Failed: {reason}'**
  String payoutFailed(String reason);

  /// Available balance in the payout dialog.
  ///
  /// In en, this message translates to:
  /// **'Available: {amount} VND'**
  String payoutDialogAvailable(String amount);

  /// Minimum payout in the payout dialog.
  ///
  /// In en, this message translates to:
  /// **'Min: {amount} VND'**
  String payoutDialogMin(String amount);

  /// No description provided for @payoutDialogDescription.
  ///
  /// In en, this message translates to:
  /// **'The full available balance will be requested and paid to the bank account saved in your PT profile.'**
  String get payoutDialogDescription;

  /// No description provided for @payoutDialogRequest.
  ///
  /// In en, this message translates to:
  /// **'Request'**
  String get payoutDialogRequest;

  /// No description provided for @earningsStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get earningsStatusPending;

  /// No description provided for @earningsStatusReleased.
  ///
  /// In en, this message translates to:
  /// **'Released'**
  String get earningsStatusReleased;

  /// No description provided for @earningsStatusPaidOut.
  ///
  /// In en, this message translates to:
  /// **'Paid Out'**
  String get earningsStatusPaidOut;

  /// No description provided for @payoutStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get payoutStatusPending;

  /// No description provided for @payoutStatusProcessing.
  ///
  /// In en, this message translates to:
  /// **'Processing'**
  String get payoutStatusProcessing;

  /// No description provided for @payoutStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get payoutStatusCompleted;

  /// No description provided for @payoutStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get payoutStatusFailed;

  /// No description provided for @payoutStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get payoutStatusCancelled;

  /// No description provided for @bookingStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get bookingStatusPending;

  /// No description provided for @bookingStatusConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get bookingStatusConfirmed;

  /// No description provided for @bookingStatusInProgress.
  ///
  /// In en, this message translates to:
  /// **'In Progress'**
  String get bookingStatusInProgress;

  /// No description provided for @bookingStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get bookingStatusCompleted;

  /// No description provided for @bookingStatusCancelledByClient.
  ///
  /// In en, this message translates to:
  /// **'Cancelled by Client'**
  String get bookingStatusCancelledByClient;

  /// No description provided for @bookingStatusCancelledByPt.
  ///
  /// In en, this message translates to:
  /// **'Cancelled by PT'**
  String get bookingStatusCancelledByPt;

  /// No description provided for @bookingStatusNoShowClient.
  ///
  /// In en, this message translates to:
  /// **'No Show (Client)'**
  String get bookingStatusNoShowClient;

  /// No description provided for @bookingStatusNoShowPt.
  ///
  /// In en, this message translates to:
  /// **'No Show (PT)'**
  String get bookingStatusNoShowPt;

  /// No description provided for @bookingStatusRefunded.
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get bookingStatusRefunded;

  /// No description provided for @bookingStatusDisputed.
  ///
  /// In en, this message translates to:
  /// **'Disputed'**
  String get bookingStatusDisputed;

  /// No description provided for @bookingStatusExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get bookingStatusExpired;

  /// No description provided for @ptStatusDraft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get ptStatusDraft;

  /// No description provided for @ptStatusPendingReview.
  ///
  /// In en, this message translates to:
  /// **'Pending Review'**
  String get ptStatusPendingReview;

  /// No description provided for @ptStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get ptStatusActive;

  /// No description provided for @ptStatusSuspended.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get ptStatusSuspended;

  /// No description provided for @ptStatusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get ptStatusRejected;

  /// No description provided for @sessionStateBooked.
  ///
  /// In en, this message translates to:
  /// **'Booked'**
  String get sessionStateBooked;

  /// No description provided for @sessionStateCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get sessionStateCompleted;

  /// No description provided for @sessionStateCanceled.
  ///
  /// In en, this message translates to:
  /// **'Canceled'**
  String get sessionStateCanceled;

  /// No description provided for @roleClient.
  ///
  /// In en, this message translates to:
  /// **'Client'**
  String get roleClient;

  /// No description provided for @rolePt.
  ///
  /// In en, this message translates to:
  /// **'PT'**
  String get rolePt;

  /// No description provided for @roleAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get roleAdmin;

  /// No description provided for @errorNoInternetConnection.
  ///
  /// In en, this message translates to:
  /// **'No internet connection'**
  String get errorNoInternetConnection;

  /// No description provided for @errorInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Invalid email or password'**
  String get errorInvalidCredentials;

  /// No description provided for @errorEmailNotConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Please confirm your email before signing in'**
  String get errorEmailNotConfirmed;

  /// No description provided for @errorEmailAlreadyUsed.
  ///
  /// In en, this message translates to:
  /// **'Email is already in use'**
  String get errorEmailAlreadyUsed;

  /// No description provided for @errorWeakPassword.
  ///
  /// In en, this message translates to:
  /// **'Password is too weak (minimum 6 characters)'**
  String get errorWeakPassword;

  /// No description provided for @errorInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Invalid email'**
  String get errorInvalidEmail;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong, please try again later'**
  String get errorGeneric;

  /// No description provided for @errorUserNotFound.
  ///
  /// In en, this message translates to:
  /// **'User not found'**
  String get errorUserNotFound;

  /// No description provided for @errorSignUpFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to sign up'**
  String get errorSignUpFailed;

  /// No description provided for @errorSignOutFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to sign out'**
  String get errorSignOutFailed;

  /// No description provided for @errorNoUserSignedIn.
  ///
  /// In en, this message translates to:
  /// **'No user signed in'**
  String get errorNoUserSignedIn;

  /// No description provided for @errorUserDataNotFound.
  ///
  /// In en, this message translates to:
  /// **'User data not found'**
  String get errorUserDataNotFound;

  /// No description provided for @errorGetCurrentUserFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to get current user'**
  String get errorGetCurrentUserFailed;

  /// No description provided for @errorMissingCredentials.
  ///
  /// In en, this message translates to:
  /// **'Please enter both email and password'**
  String get errorMissingCredentials;

  /// No description provided for @errorLoginRequiredToBook.
  ///
  /// In en, this message translates to:
  /// **'Login required to book a session'**
  String get errorLoginRequiredToBook;

  /// No description provided for @errorSlotNotFound.
  ///
  /// In en, this message translates to:
  /// **'Slot not found'**
  String get errorSlotNotFound;

  /// No description provided for @errorSlotUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Slot is no longer available'**
  String get errorSlotUnavailable;

  /// No description provided for @errorServicePackageNotFound.
  ///
  /// In en, this message translates to:
  /// **'Service package not found for slot'**
  String get errorServicePackageNotFound;

  /// No description provided for @errorServicePackageRequired.
  ///
  /// In en, this message translates to:
  /// **'Service package required'**
  String get errorServicePackageRequired;

  /// No description provided for @errorLoginRequired.
  ///
  /// In en, this message translates to:
  /// **'Login required'**
  String get errorLoginRequired;

  /// No description provided for @errorLoginRequiredToCancel.
  ///
  /// In en, this message translates to:
  /// **'Login required to cancel a booking'**
  String get errorLoginRequiredToCancel;

  /// No description provided for @errorBookingNotFound.
  ///
  /// In en, this message translates to:
  /// **'Booking not found'**
  String get errorBookingNotFound;

  /// No description provided for @errorNotAllowedToCancel.
  ///
  /// In en, this message translates to:
  /// **'You are not allowed to cancel this booking'**
  String get errorNotAllowedToCancel;

  /// No description provided for @errorBookingCannotBeCancelled.
  ///
  /// In en, this message translates to:
  /// **'This booking can no longer be cancelled'**
  String get errorBookingCannotBeCancelled;

  /// No description provided for @errorBelowMinimumPayout.
  ///
  /// In en, this message translates to:
  /// **'Available balance is below the minimum payout'**
  String get errorBelowMinimumPayout;

  /// No description provided for @errorBankDetailsMissing.
  ///
  /// In en, this message translates to:
  /// **'Bank details not configured in profile'**
  String get errorBankDetailsMissing;

  /// No description provided for @errorPtNotAuthenticated.
  ///
  /// In en, this message translates to:
  /// **'PT not authenticated'**
  String get errorPtNotAuthenticated;

  /// No description provided for @errorRequestPayoutFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to request payout'**
  String get errorRequestPayoutFailed;

  /// Validation error when requesting less than the payout minimum.
  ///
  /// In en, this message translates to:
  /// **'Minimum payout amount is {amount} VND'**
  String errorMinimumPayoutAmount(String amount);

  /// Unexpected error while loading earnings.
  ///
  /// In en, this message translates to:
  /// **'Error fetching earnings: {error}'**
  String errorFetchingEarnings(String error);

  /// No description provided for @errorUserNotAuthenticated.
  ///
  /// In en, this message translates to:
  /// **'User not authenticated'**
  String get errorUserNotAuthenticated;

  /// No description provided for @errorRatingRange.
  ///
  /// In en, this message translates to:
  /// **'Rating must be between 1 and 5'**
  String get errorRatingRange;

  /// No description provided for @errorSubmitReviewFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to submit review'**
  String get errorSubmitReviewFailed;

  /// No description provided for @errorReviewAlreadyExists.
  ///
  /// In en, this message translates to:
  /// **'Review already exists for this booking'**
  String get errorReviewAlreadyExists;

  /// No description provided for @errorLoadTrainersFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load trainers'**
  String get errorLoadTrainersFailed;

  /// No description provided for @errorSearchTrainersFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not search trainers'**
  String get errorSearchTrainersFailed;

  /// No description provided for @errorUpdateFavoriteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update favorite'**
  String get errorUpdateFavoriteFailed;

  /// No description provided for @errorLoadFavoritesFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load favorites'**
  String get errorLoadFavoritesFailed;

  /// No description provided for @errorSignInToFavorite.
  ///
  /// In en, this message translates to:
  /// **'Sign in to save favorite trainers'**
  String get errorSignInToFavorite;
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
      <String>['en', 'vi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'vi':
      return AppLocalizationsVi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
