// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'OnTrain';

  @override
  String get commonBack => 'Back';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonConfirm => 'Confirm';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonPersonalTrainer => 'Personal Trainer';

  @override
  String get commonUnknownError => 'Unknown error';

  @override
  String get commonPasswordLabel => 'Password';

  @override
  String get commonPasswordHint => 'Enter your password';

  @override
  String get commonEmailLabel => 'Email';

  @override
  String get commonDateOfBirthLabel => 'Date of Birth';

  @override
  String vndAmount(String amount) {
    return '$amount VND';
  }

  @override
  String yearsCount(String years) {
    return '$years years';
  }

  @override
  String get navHome => 'Home';

  @override
  String get navFindPt => 'Find PT';

  @override
  String get navSessions => 'Sessions';

  @override
  String get navProfile => 'Profile';

  @override
  String get homeGreeting => 'Hi, WelcomeBack';

  @override
  String get homeLoading => 'Loading...';

  @override
  String get homeCategory => 'Category';

  @override
  String get homeCategoryFavorite => 'Favorite';

  @override
  String get homeCategoryPt => 'PT';

  @override
  String get homeCategoryGym => 'GYM';

  @override
  String get homeCategorySpecialties => 'Specialties';

  @override
  String get homeCategoryRecords => 'Records';

  @override
  String get homeCalendarEmpty => 'No sessions on this day';

  @override
  String get homeCalendarError => 'Could not load sessions';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsTooltip => 'Notifications';

  @override
  String notificationsTooltipUnread(String count) {
    return 'Notifications, $count unread';
  }

  @override
  String get configNoCredentialsTitle => 'Supabase is not configured';

  @override
  String get configNoCredentialsBody =>
      'This build has no Supabase credentials, so the app cannot sign in.';

  @override
  String get configReadAtBuildBody =>
      'They are read at build time. No project URL or key is stored in the repository.';

  @override
  String get configMissingValues => 'Missing build values';

  @override
  String get configFixIt => 'Fix it';

  @override
  String get configStep1Title =>
      'Copy the template and fill in your project values.';

  @override
  String get configStep2Title => 'Run the app with that file.';

  @override
  String get configNote =>
      'For CI or one-off builds you can pass the values directly: --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...';

  @override
  String get signInTitle => 'Sign In';

  @override
  String get signInWelcome => 'Welcome';

  @override
  String get signInEmailLabel => 'EMAIL';

  @override
  String get signInEmailHint => 'Enter your email';

  @override
  String get signInNoAccount => 'Don\'t have an account? ';

  @override
  String get signInSignUpLink => 'Sign Up';

  @override
  String get signInSuccess => 'Signed in successfully!';

  @override
  String get signInFailed => 'Sign in failed';

  @override
  String get signInOrWith => 'or sign in with';

  @override
  String get signInWithGoogle => 'Continue with Google';

  @override
  String get signInGoogleFailed => 'Could not open Google sign-in';

  @override
  String get signUpTitle => 'Sign up';

  @override
  String get signUpNameLabel => 'Enter your name';

  @override
  String get signUpNameHint => 'your name';

  @override
  String get signUpEmailHint => 'your email';

  @override
  String get signUpAccountTypeLabel => 'Account Type';

  @override
  String get signUpSelectRoleHint => 'Select role';

  @override
  String get signUpButton => 'Sign Up';

  @override
  String get signUpOrWith => 'or sign up with';

  @override
  String get signUpHaveAccount => 'Already have an account? ';

  @override
  String get signUpLogInLink => 'Log In';

  @override
  String get signUpMissingInfo =>
      'Please fill in all fields and choose an account type';

  @override
  String get signUpSuccess => 'Signed up successfully!';

  @override
  String signUpFailed(String error) {
    return 'Sign up failed: $error';
  }

  @override
  String get signUpWithGoogle => 'Sign up with Google';

  @override
  String get signUpGoogleFailed => 'Could not open Google sign-up';

  @override
  String get ptListTitle => 'Personal Trainer';

  @override
  String get ptListSearchHint => 'Seach ....';

  @override
  String get filtersTooltip => 'Filters';

  @override
  String specialtyChip(String specialty) {
    return 'Specialty: $specialty';
  }

  @override
  String get clearSpecialtyTooltip => 'Clear specialty filter';

  @override
  String get clearFiltersTooltip => 'Clear filters';

  @override
  String get paginationPrevious => 'Previous page';

  @override
  String paginationPage(String page) {
    return 'Page $page';
  }

  @override
  String get paginationNext => 'Next page';

  @override
  String get ptListErrorTitle => 'Couldn\'t load trainers';

  @override
  String get ptListErrorFallback => 'Check your connection and try again.';

  @override
  String get ptListTryAgain => 'Try again';

  @override
  String get ptListEmptyFiltered => 'No trainers match these filters';

  @override
  String get ptListEmpty => 'No trainers available yet';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String get favoritesTitle => 'Favorite Trainers';

  @override
  String get favoritesEmptyTitle => 'No favorite trainers yet';

  @override
  String get favoritesEmptyBody =>
      'Tap the heart on a trainer to save them here.';

  @override
  String get favoritesBrowse => 'Browse trainers';

  @override
  String get favoritesErrorTitle => 'Couldn\'t load favorites';

  @override
  String get favoritesErrorFallback => 'Check your connection and try again.';

  @override
  String get favoritesTryAgain => 'Try again';

  @override
  String get favoritesRemoveTooltip => 'Remove from favorites';

  @override
  String get filtersTitle => 'Filters';

  @override
  String get filtersReset => 'Reset';

  @override
  String get filtersGender => 'Gender';

  @override
  String get genderMale => 'Male';

  @override
  String get genderFemale => 'Female';

  @override
  String get genderOther => 'Other';

  @override
  String get genderPreferNotToSay => 'Prefer not to say';

  @override
  String get filtersTopRated => 'Top rated (4.5 stars and up)';

  @override
  String get filtersExperience => 'Work experience';

  @override
  String get experienceJunior => '1-5 years';

  @override
  String get experienceMid => '6-9 years';

  @override
  String get experienceSenior => '10+ years';

  @override
  String get filtersAge => 'Age';

  @override
  String get filtersAgeHint => 'Turn on to filter by age.';

  @override
  String get filtersApply => 'Apply Filters';

  @override
  String filterSummaryYearsRange(String min, String max) {
    return '$min-$max yrs';
  }

  @override
  String filterSummaryYearsMin(String min) {
    return '$min+ yrs';
  }

  @override
  String filterSummaryYearsMax(String max) {
    return 'Up to $max yrs';
  }

  @override
  String get filterSummaryTopRated => 'Top rated';

  @override
  String get sessionsTitle => 'All Appointment';

  @override
  String get disputesTitle => 'Disputes';

  @override
  String get sessionsCompletedTab => 'Completed';

  @override
  String get sessionsUpcomingTab => 'Upcoming';

  @override
  String get sessionsCancelledTab => 'Cancelled';

  @override
  String get sessionsEmptyCompleted => 'No completed sessions yet';

  @override
  String get sessionsEmptyUpcoming => 'No upcoming sessions';

  @override
  String get sessionsEmptyCancelled => 'No cancelled sessions';

  @override
  String sessionPtPrefix(String name) {
    return 'PT. $name';
  }

  @override
  String sessionClientPrefix(String name) {
    return 'Client: $name';
  }

  @override
  String get sessionRebook => 'ReBook';

  @override
  String get sessionReview => 'Review';

  @override
  String get sessionDetails => 'Details';

  @override
  String get sessionAddReview => 'Add Review';

  @override
  String get bookingConfirmTitle => 'Confirm booking';

  @override
  String bookingConfirmMessage(
    String start,
    String end,
    String package,
    String price,
    String date,
  ) {
    return 'Book $start - $end with $package ($price VND) on $date?';
  }

  @override
  String get bookingThisPackage => 'this package';

  @override
  String bookingSuccessSnack(String time) {
    return 'Session booked for $time';
  }

  @override
  String bookingFailedSnack(String error) {
    return 'Booking failed: $error';
  }

  @override
  String get bookingSlotsEmpty => 'No available slots for this day';

  @override
  String get bookingGeneralPackage => 'General';

  @override
  String bookingDurationMinutes(String minutes) {
    return '$minutes min';
  }

  @override
  String get bookingBooked => 'Booked';

  @override
  String get cancelTitle => 'Cancel appointment';

  @override
  String get cancelSelectReason => 'Please select a reason';

  @override
  String cancelFee(String amount) {
    return 'Fee: $amount VND';
  }

  @override
  String get cancelNoFee => 'No fee';

  @override
  String cancelRefund(String amount) {
    return 'Refund: $amount VND';
  }

  @override
  String get cancelNoRefund => 'No refund';

  @override
  String cancelSuccessSnack(String fee, String refund) {
    return 'Booking cancelled. $fee. $refund';
  }

  @override
  String get cancelFailed => 'Cancellation failed';

  @override
  String get cancelPrompt =>
      'Are you sure you want to cancel this appointment?';

  @override
  String get cancelOkSoon => 'It is ok to cancel if you announce soon enough';

  @override
  String get cancelCustomHint => 'Enter additional reason (optional)...';

  @override
  String get cancelSubmit => 'Cancel Appointment';

  @override
  String get cancelPolicyTitle => 'Cancellation Policy';

  @override
  String get cancelPolicyDetails =>
      '• Free cancellation: > 24 hours before session\n• Late cancellation (≤ 24h): 50% fee\n• No-show: 100% fee (no refund)\n• Admin cancellation: No fee';

  @override
  String get cancelReasonRescheduling => 'Reschedule';

  @override
  String get cancelReasonUnexpectedWork => 'Unexpected work';

  @override
  String get cancelReasonWeather => 'Bad weather';

  @override
  String get cancelReasonOthers => 'Other reason';

  @override
  String get disputesError => 'Error loading disputes';

  @override
  String get disputesEmpty => 'No disputes yet';

  @override
  String disputeBookingRef(String id) {
    return 'Booking: $id...';
  }

  @override
  String disputeRaised(String date) {
    return 'Raised: $date';
  }

  @override
  String get disputeUnknown => 'Unknown';

  @override
  String get disputeReasonLabel => 'Reason:';

  @override
  String get disputeResolutionLabel => 'Resolution:';

  @override
  String disputeResolved(String date) {
    return 'Resolved: $date';
  }

  @override
  String disputeResolvedBy(String name) {
    return 'Resolved by: $name';
  }

  @override
  String get disputeStatusOpen => 'Open';

  @override
  String get disputeStatusResolvedClient => 'Resolved (Client)';

  @override
  String get disputeStatusResolvedPt => 'Resolved (PT)';

  @override
  String get disputeStatusResolvedSplit => 'Resolved (Split)';

  @override
  String get disputeStatusRefunded => 'Refunded';

  @override
  String get notificationsMarkAllRead => 'Mark all read';

  @override
  String get notificationsError => 'Error loading notifications';

  @override
  String get notificationsEmpty => 'No notifications yet';

  @override
  String get notificationsBookingUnavailable =>
      'This booking is no longer available.';

  @override
  String get ptcvFocusLabel => 'Focus : ';

  @override
  String get ptcvBooking => 'Booking';

  @override
  String get reviewTitle => 'Review';

  @override
  String get reviewHeading => 'Review Your Personal Trainer';

  @override
  String get reviewSelectRating => 'Please select a rating';

  @override
  String get reviewFailed => 'Failed to submit review';

  @override
  String get reviewThankYouTitle => 'Thank You!';

  @override
  String get reviewThankYouBody =>
      'Your review has been submitted successfully.';

  @override
  String get reviewOk => 'OK';

  @override
  String get reviewSubmit => 'Submit Review';

  @override
  String get reviewCommentHint => 'Write your review here (optional)...';

  @override
  String get yourSessionTitle => 'Booking Details';

  @override
  String yourSessionFocus(String notes) {
    return 'Focus : $notes';
  }

  @override
  String get yourSessionBookingFor => 'Booking for';

  @override
  String get yourSessionAnotherPerson => 'another person';

  @override
  String get yourSessionPayment => 'Payment';

  @override
  String get yourSessionCancel => 'Cancel';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profileMyEarnings => 'My Earnings';

  @override
  String get profileFavorite => 'Favorite';

  @override
  String get profilePayment => 'Payment';

  @override
  String get profilePrivate => 'Private';

  @override
  String get profileSettings => 'Settings';

  @override
  String get profileHelps => 'Helps';

  @override
  String get profileLogOut => 'Log Out';

  @override
  String get updateFullName => 'Full Name';

  @override
  String get updatePhoneNumber => 'Phone Number';

  @override
  String get profileEditTitle => 'Edit Profile';

  @override
  String get profileEditTooltip => 'Edit profile';

  @override
  String get profileUnknownUser => 'OnTrain user';

  @override
  String get profilePhoneNotSet => 'Phone not set';

  @override
  String get profileDateNotSet => 'Not set';

  @override
  String get profileSave => 'Save Changes';

  @override
  String get profileSaveField => 'Save';

  @override
  String get profileSaved => 'Profile updated';

  @override
  String get profileNameRequired => 'Please enter your full name';

  @override
  String get profileGenderLabel => 'Gender';

  @override
  String get profileGenderUnset => 'Not set';

  @override
  String get profileChangeAvatar => 'Change profile picture';

  @override
  String get avatarUploaded => 'Profile picture updated';

  @override
  String get avatarUploadFailed => 'Could not update profile picture';

  @override
  String get specialtiesTitle => 'Specialties';

  @override
  String get specialtiesSearchHint => 'Search specialties...';

  @override
  String get specialtiesBrowse => 'Browse Categories';

  @override
  String get specialtiesBackHome => 'Back to Home';

  @override
  String get specialtyWeightLossTitle => 'Weight Loss';

  @override
  String get specialtyWeightLossDesc =>
      'Programs focused on fat burning and healthy weight reduction.';

  @override
  String get specialtyBodybuildingTitle => 'Bodybuilding';

  @override
  String get specialtyBodybuildingDesc =>
      'Muscle hypertrophy and strength training for peak physique.';

  @override
  String get specialtyYogaTitle => 'Yoga & Flexibility';

  @override
  String get specialtyYogaDesc =>
      'Enhance your range of motion and find inner peace.';

  @override
  String get specialtyCardioTitle => 'Cardio & HIIT';

  @override
  String get specialtyCardioDesc =>
      'High-intensity interval training to boost heart health.';

  @override
  String get specialtyNutritionTitle => 'Nutrition Coaching';

  @override
  String get specialtyNutritionDesc =>
      'Personalized meal plans and dietary guidance.';

  @override
  String get specialtyRehabTitle => 'Rehabilitation';

  @override
  String get specialtyRehabDesc =>
      'Recover from injuries with specialized corrective exercises.';

  @override
  String get earningsTitle => 'Earnings';

  @override
  String get earningsAvailableBalance => 'Available Balance';

  @override
  String get earningsPending => 'Pending';

  @override
  String get earningsPaidOut => 'Paid Out';

  @override
  String get earningsRequestPayout => 'Request Payout';

  @override
  String earningsMinimumHint(String min, String available) {
    return 'Minimum payout: $min VND. Your available balance: $available VND';
  }

  @override
  String get earningsHistory => 'Earnings History';

  @override
  String get earningsEmpty => 'No earnings yet';

  @override
  String get payoutHistory => 'Payout History';

  @override
  String get payoutsEmpty => 'No payouts requested yet';

  @override
  String get earningsError => 'Error loading earnings';

  @override
  String earningsBookingRef(String id) {
    return 'Booking: $id...';
  }

  @override
  String earningsGross(String amount) {
    return 'Gross: $amount VND';
  }

  @override
  String earningsNet(String amount) {
    return 'Net: $amount VND';
  }

  @override
  String payoutRequested(String date) {
    return 'Requested: $date';
  }

  @override
  String payoutProcessed(String date) {
    return 'Processed: $date';
  }

  @override
  String payoutFailed(String reason) {
    return 'Failed: $reason';
  }

  @override
  String payoutDialogAvailable(String amount) {
    return 'Available: $amount VND';
  }

  @override
  String payoutDialogMin(String amount) {
    return 'Min: $amount VND';
  }

  @override
  String get payoutDialogDescription =>
      'The full available balance will be requested and paid to the bank account saved in your PT profile.';

  @override
  String get payoutDialogRequest => 'Request';

  @override
  String get earningsStatusPending => 'Pending';

  @override
  String get earningsStatusReleased => 'Released';

  @override
  String get earningsStatusPaidOut => 'Paid Out';

  @override
  String get payoutStatusPending => 'Pending';

  @override
  String get payoutStatusProcessing => 'Processing';

  @override
  String get payoutStatusCompleted => 'Completed';

  @override
  String get payoutStatusFailed => 'Failed';

  @override
  String get payoutStatusCancelled => 'Cancelled';

  @override
  String get bookingStatusPending => 'Pending';

  @override
  String get bookingStatusConfirmed => 'Confirmed';

  @override
  String get bookingStatusInProgress => 'In Progress';

  @override
  String get bookingStatusCompleted => 'Completed';

  @override
  String get bookingStatusCancelledByClient => 'Cancelled by Client';

  @override
  String get bookingStatusCancelledByPt => 'Cancelled by PT';

  @override
  String get bookingStatusNoShowClient => 'No Show (Client)';

  @override
  String get bookingStatusNoShowPt => 'No Show (PT)';

  @override
  String get bookingStatusRefunded => 'Refunded';

  @override
  String get bookingStatusDisputed => 'Disputed';

  @override
  String get bookingStatusExpired => 'Expired';

  @override
  String get ptStatusDraft => 'Draft';

  @override
  String get ptStatusPendingReview => 'Pending Review';

  @override
  String get ptStatusActive => 'Active';

  @override
  String get ptStatusSuspended => 'Suspended';

  @override
  String get ptStatusRejected => 'Rejected';

  @override
  String get sessionStateBooked => 'Booked';

  @override
  String get sessionStateCompleted => 'Completed';

  @override
  String get sessionStateCanceled => 'Canceled';

  @override
  String get roleClient => 'Client';

  @override
  String get rolePt => 'PT';

  @override
  String get roleAdmin => 'Admin';

  @override
  String get errorNoInternetConnection => 'No internet connection';

  @override
  String get errorInvalidCredentials => 'Invalid email or password';

  @override
  String get errorEmailNotConfirmed =>
      'Please confirm your email before signing in';

  @override
  String get errorEmailAlreadyUsed => 'Email is already in use';

  @override
  String get errorWeakPassword => 'Password is too weak (minimum 6 characters)';

  @override
  String get errorInvalidEmail => 'Invalid email';

  @override
  String get errorGeneric => 'Something went wrong, please try again later';

  @override
  String get errorUserNotFound => 'User not found';

  @override
  String get errorSignUpFailed => 'Failed to sign up';

  @override
  String get errorSignOutFailed => 'Failed to sign out';

  @override
  String get errorNoUserSignedIn => 'No user signed in';

  @override
  String get errorUserDataNotFound => 'User data not found';

  @override
  String get errorGetCurrentUserFailed => 'Failed to get current user';

  @override
  String get errorMissingCredentials => 'Please enter both email and password';

  @override
  String get errorLoginRequiredToBook => 'Login required to book a session';

  @override
  String get errorSlotNotFound => 'Slot not found';

  @override
  String get errorSlotUnavailable => 'Slot is no longer available';

  @override
  String get errorServicePackageNotFound =>
      'Service package not found for slot';

  @override
  String get errorServicePackageRequired => 'Service package required';

  @override
  String get errorLoginRequired => 'Login required';

  @override
  String get errorLoginRequiredToCancel => 'Login required to cancel a booking';

  @override
  String get errorBookingNotFound => 'Booking not found';

  @override
  String get errorNotAllowedToCancel =>
      'You are not allowed to cancel this booking';

  @override
  String get errorBookingCannotBeCancelled =>
      'This booking can no longer be cancelled';

  @override
  String get errorBelowMinimumPayout =>
      'Available balance is below the minimum payout';

  @override
  String get errorBankDetailsMissing =>
      'Bank details not configured in profile';

  @override
  String get errorPtNotAuthenticated => 'PT not authenticated';

  @override
  String get errorRequestPayoutFailed => 'Failed to request payout';

  @override
  String errorMinimumPayoutAmount(String amount) {
    return 'Minimum payout amount is $amount VND';
  }

  @override
  String errorFetchingEarnings(String error) {
    return 'Error fetching earnings: $error';
  }

  @override
  String get errorUserNotAuthenticated => 'User not authenticated';

  @override
  String get errorRatingRange => 'Rating must be between 1 and 5';

  @override
  String get errorSubmitReviewFailed => 'Failed to submit review';

  @override
  String get errorReviewAlreadyExists =>
      'Review already exists for this booking';

  @override
  String get errorLoadTrainersFailed => 'Could not load trainers';

  @override
  String get errorSearchTrainersFailed => 'Could not search trainers';

  @override
  String get errorUpdateFavoriteFailed => 'Could not update favorite';

  @override
  String get errorLoadFavoritesFailed => 'Could not load favorites';

  @override
  String get errorSignInToFavorite => 'Sign in to save favorite trainers';
}
