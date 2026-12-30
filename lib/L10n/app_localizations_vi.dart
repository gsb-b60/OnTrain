// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class AppLocalizationsVi extends AppLocalizations {
  AppLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get appTitle => 'OnTrain';

  @override
  String get commonBack => 'Quay lại';

  @override
  String get commonCancel => 'Hủy';

  @override
  String get commonConfirm => 'Xác nhận';

  @override
  String get commonRetry => 'Thử lại';

  @override
  String get commonPersonalTrainer => 'Huấn luyện viên cá nhân';

  @override
  String get commonUnknownError => 'Lỗi không xác định';

  @override
  String get commonPasswordLabel => 'Mật khẩu';

  @override
  String get commonPasswordHint => 'Nhập mật khẩu';

  @override
  String get commonEmailLabel => 'Email';

  @override
  String get commonDateOfBirthLabel => 'Ngày sinh';

  @override
  String vndAmount(String amount) {
    return '$amount VND';
  }

  @override
  String yearsCount(String years) {
    return '$years tuổi';
  }

  @override
  String get navHome => 'Trang chủ';

  @override
  String get navFindPt => 'Tìm PT';

  @override
  String get navSessions => 'Buổi tập';

  @override
  String get navProfile => 'Hồ sơ';

  @override
  String get homeGreeting => 'Xin chào, chào mừng trở lại';

  @override
  String get homeLoading => 'Đang tải...';

  @override
  String get homeCategory => 'Danh mục';

  @override
  String get homeCategoryFavorite => 'Yêu thích';

  @override
  String get homeCategoryPt => 'PT';

  @override
  String get homeCategoryGym => 'GYM';

  @override
  String get homeCategorySpecialties => 'Chuyên môn';

  @override
  String get homeCategoryRecords => 'Lịch sử';

  @override
  String get homeCalendarEmpty => 'Không có buổi tập nào trong ngày này';

  @override
  String get homeCalendarError => 'Không thể tải buổi tập';

  @override
  String get notificationsTitle => 'Thông báo';

  @override
  String get notificationsTooltip => 'Thông báo';

  @override
  String notificationsTooltipUnread(String count) {
    return 'Thông báo, $count chưa đọc';
  }

  @override
  String get configNoCredentialsTitle => 'Chưa cấu hình Supabase';

  @override
  String get configNoCredentialsBody =>
      'Bản build này không có thông tin đăng nhập Supabase nên ứng dụng không thể đăng nhập.';

  @override
  String get configReadAtBuildBody =>
      'Các giá trị này được đọc khi build. Không có URL dự án hay khóa nào được lưu trong kho mã.';

  @override
  String get configMissingValues => 'Giá trị build còn thiếu';

  @override
  String get configFixIt => 'Cách khắc phục';

  @override
  String get configStep1Title =>
      'Sao chép tệp mẫu và điền giá trị dự án của bạn.';

  @override
  String get configStep2Title => 'Chạy ứng dụng với tệp đó.';

  @override
  String get configNote =>
      'Với CI hoặc bản build dùng một lần, bạn có thể truyền giá trị trực tiếp: --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...';

  @override
  String get signInTitle => 'Đăng nhập';

  @override
  String get signInWelcome => 'Chào mừng';

  @override
  String get signInEmailLabel => 'EMAIL';

  @override
  String get signInEmailHint => 'Nhập email của bạn';

  @override
  String get signInNoAccount => 'Chưa có tài khoản? ';

  @override
  String get signInSignUpLink => 'Đăng ký';

  @override
  String get signInSuccess => 'Đăng nhập thành công!';

  @override
  String get signInFailed => 'Đăng nhập thất bại';

  @override
  String get signInOrWith => 'hoặc đăng nhập bằng';

  @override
  String get signInWithGoogle => 'Tiếp tục với Google';

  @override
  String get signInGoogleFailed => 'Không thể mở đăng nhập Google';

  @override
  String get signUpTitle => 'Đăng ký';

  @override
  String get signUpNameLabel => 'Nhập tên của bạn';

  @override
  String get signUpNameHint => 'tên của bạn';

  @override
  String get signUpEmailHint => 'email của bạn';

  @override
  String get signUpAccountTypeLabel => 'Loại tài khoản';

  @override
  String get signUpSelectRoleHint => 'Chọn vai trò';

  @override
  String get signUpButton => 'Đăng ký';

  @override
  String get signUpOrWith => 'hoặc đăng ký bằng';

  @override
  String get signUpHaveAccount => 'Đã có tài khoản? ';

  @override
  String get signUpLogInLink => 'Đăng nhập';

  @override
  String get signUpMissingInfo =>
      'Hãy điền đầy đủ thông tin và chọn loại tài khoản';

  @override
  String get signUpSuccess => 'Đăng ký thành công!';

  @override
  String signUpFailed(String error) {
    return 'Đăng ký thất bại: $error';
  }

  @override
  String get signUpWithGoogle => 'Đăng ký với Google';

  @override
  String get signUpGoogleFailed => 'Không thể mở đăng ký Google';

  @override
  String get ptListTitle => 'Huấn luyện viên cá nhân';

  @override
  String get ptListSearchHint => 'Tìm kiếm...';

  @override
  String get filtersTooltip => 'Bộ lọc';

  @override
  String specialtyChip(String specialty) {
    return 'Chuyên môn: $specialty';
  }

  @override
  String get clearSpecialtyTooltip => 'Xóa bộ lọc chuyên môn';

  @override
  String get clearFiltersTooltip => 'Xóa bộ lọc';

  @override
  String get paginationPrevious => 'Trang trước';

  @override
  String paginationPage(String page) {
    return 'Trang $page';
  }

  @override
  String get paginationNext => 'Trang sau';

  @override
  String get ptListErrorTitle => 'Không thể tải huấn luyện viên';

  @override
  String get ptListErrorFallback => 'Kiểm tra kết nối và thử lại.';

  @override
  String get ptListTryAgain => 'Thử lại';

  @override
  String get ptListEmptyFiltered =>
      'Không có huấn luyện viên phù hợp với bộ lọc';

  @override
  String get ptListEmpty => 'Chưa có huấn luyện viên nào';

  @override
  String get clearFilters => 'Xóa bộ lọc';

  @override
  String get favoritesTitle => 'Huấn luyện viên yêu thích';

  @override
  String get favoritesEmptyTitle => 'Chưa có huấn luyện viên yêu thích';

  @override
  String get favoritesEmptyBody =>
      'Nhấn vào trái tim trên huấn luyện viên để lưu vào đây.';

  @override
  String get favoritesBrowse => 'Khám phá huấn luyện viên';

  @override
  String get favoritesErrorTitle => 'Không thể tải danh sách yêu thích';

  @override
  String get favoritesErrorFallback => 'Kiểm tra kết nối và thử lại.';

  @override
  String get favoritesTryAgain => 'Thử lại';

  @override
  String get favoritesRemoveTooltip => 'Bỏ khỏi yêu thích';

  @override
  String get filtersTitle => 'Bộ lọc';

  @override
  String get filtersReset => 'Đặt lại';

  @override
  String get filtersGender => 'Giới tính';

  @override
  String get genderMale => 'Nam';

  @override
  String get genderFemale => 'Nữ';

  @override
  String get genderOther => 'Khác';

  @override
  String get genderPreferNotToSay => 'Không muốn tiết lộ';

  @override
  String get filtersTopRated => 'Đánh giá cao (4.5 sao trở lên)';

  @override
  String get filtersExperience => 'Kinh nghiệm làm việc';

  @override
  String get experienceJunior => '1-5 năm';

  @override
  String get experienceMid => '6-9 năm';

  @override
  String get experienceSenior => '10+ năm';

  @override
  String get filtersAge => 'Độ tuổi';

  @override
  String get filtersAgeHint => 'Bật để lọc theo độ tuổi.';

  @override
  String get filtersApply => 'Áp dụng bộ lọc';

  @override
  String filterSummaryYearsRange(String min, String max) {
    return '$min-$max tuổi';
  }

  @override
  String filterSummaryYearsMin(String min) {
    return 'Từ $min tuổi';
  }

  @override
  String filterSummaryYearsMax(String max) {
    return 'Tối đa $max tuổi';
  }

  @override
  String get filterSummaryTopRated => 'Đánh giá cao';

  @override
  String get sessionsTitle => 'Tất cả lịch hẹn';

  @override
  String get disputesTitle => 'Khiếu nại';

  @override
  String get sessionsCompletedTab => 'Hoàn thành';

  @override
  String get sessionsUpcomingTab => 'Sắp tới';

  @override
  String get sessionsCancelledTab => 'Đã hủy';

  @override
  String get sessionsEmptyCompleted => 'Chưa có buổi tập nào hoàn thành';

  @override
  String get sessionsEmptyUpcoming => 'Không có buổi tập sắp tới';

  @override
  String get sessionsEmptyCancelled => 'Không có buổi tập nào bị hủy';

  @override
  String sessionPtPrefix(String name) {
    return 'PT. $name';
  }

  @override
  String sessionClientPrefix(String name) {
    return 'Khách hàng: $name';
  }

  @override
  String get sessionRebook => 'Đặt lại';

  @override
  String get sessionReview => 'Đánh giá';

  @override
  String get sessionDetails => 'Chi tiết';

  @override
  String get sessionAddReview => 'Thêm đánh giá';

  @override
  String get bookingConfirmTitle => 'Xác nhận đặt lịch';

  @override
  String bookingConfirmMessage(
    String start,
    String end,
    String package,
    String price,
    String date,
  ) {
    return 'Đặt $start - $end với $package ($price VND) vào $date?';
  }

  @override
  String get bookingThisPackage => 'gói này';

  @override
  String bookingSuccessSnack(String time) {
    return 'Đã đặt buổi tập lúc $time';
  }

  @override
  String bookingFailedSnack(String error) {
    return 'Đặt lịch thất bại: $error';
  }

  @override
  String get bookingSlotsEmpty => 'Không có khung giờ trống cho ngày này';

  @override
  String get bookingGeneralPackage => 'Chung';

  @override
  String bookingDurationMinutes(String minutes) {
    return '$minutes phút';
  }

  @override
  String get bookingBooked => 'Đã đặt';

  @override
  String get cancelTitle => 'Hủy lịch hẹn';

  @override
  String get cancelSelectReason => 'Vui lòng chọn lý do';

  @override
  String cancelFee(String amount) {
    return 'Phí: $amount VND';
  }

  @override
  String get cancelNoFee => 'Không thu phí';

  @override
  String cancelRefund(String amount) {
    return 'Hoàn tiền: $amount VND';
  }

  @override
  String get cancelNoRefund => 'Không hoàn tiền';

  @override
  String cancelSuccessSnack(String fee, String refund) {
    return 'Đã hủy lịch hẹn. $fee. $refund';
  }

  @override
  String get cancelFailed => 'Hủy lịch thất bại';

  @override
  String get cancelPrompt => 'Bạn có chắc muốn hủy lịch hẹn này không?';

  @override
  String get cancelOkSoon => 'Bạn có thể hủy nếu báo trước đủ sớm';

  @override
  String get cancelCustomHint => 'Nhập lý do bổ sung (không bắt buộc)...';

  @override
  String get cancelSubmit => 'Hủy lịch hẹn';

  @override
  String get cancelPolicyTitle => 'Chính sách hủy lịch';

  @override
  String get cancelPolicyDetails =>
      '• Hủy miễn phí: trước buổi tập > 24 giờ\n• Hủy muộn (≤ 24 giờ): phí 50%\n• Vắng mặt: phí 100% (không hoàn tiền)\n• Quản trị viên hủy: miễn phí';

  @override
  String get cancelReasonRescheduling => 'Đổi lịch';

  @override
  String get cancelReasonUnexpectedWork => 'Việc đột xuất';

  @override
  String get cancelReasonWeather => 'Thời tiết xấu';

  @override
  String get cancelReasonOthers => 'Lý do khác';

  @override
  String get disputesError => 'Lỗi tải khiếu nại';

  @override
  String get disputesEmpty => 'Chưa có khiếu nại nào';

  @override
  String disputeBookingRef(String id) {
    return 'Đặt lịch: $id...';
  }

  @override
  String disputeRaised(String date) {
    return 'Ngày tạo: $date';
  }

  @override
  String get disputeUnknown => 'Không rõ';

  @override
  String get disputeReasonLabel => 'Lý do:';

  @override
  String get disputeResolutionLabel => 'Kết quả:';

  @override
  String disputeResolved(String date) {
    return 'Đã xử lý: $date';
  }

  @override
  String disputeResolvedBy(String name) {
    return 'Người xử lý: $name';
  }

  @override
  String get disputeStatusOpen => 'Đang mở';

  @override
  String get disputeStatusResolvedClient => 'Đã xử lý (Khách hàng)';

  @override
  String get disputeStatusResolvedPt => 'Đã xử lý (PT)';

  @override
  String get disputeStatusResolvedSplit => 'Đã xử lý (Chia đôi)';

  @override
  String get disputeStatusRefunded => 'Đã hoàn tiền';

  @override
  String get notificationsMarkAllRead => 'Đánh dấu tất cả đã đọc';

  @override
  String get notificationsError => 'Lỗi tải thông báo';

  @override
  String get notificationsEmpty => 'Chưa có thông báo nào';

  @override
  String get notificationsBookingUnavailable =>
      'Buổi tập này không còn khả dụng.';

  @override
  String get ptcvFocusLabel => 'Trọng tâm: ';

  @override
  String get ptcvBooking => 'Đặt lịch';

  @override
  String get reviewTitle => 'Đánh giá';

  @override
  String get reviewHeading => 'Đánh giá huấn luyện viên cá nhân của bạn';

  @override
  String get reviewSelectRating => 'Vui lòng chọn số sao';

  @override
  String get reviewFailed => 'Gửi đánh giá thất bại';

  @override
  String get reviewThankYouTitle => 'Cảm ơn bạn!';

  @override
  String get reviewThankYouBody => 'Đánh giá của bạn đã được gửi thành công.';

  @override
  String get reviewOk => 'OK';

  @override
  String get reviewSubmit => 'Gửi đánh giá';

  @override
  String get reviewCommentHint =>
      'Viết đánh giá của bạn tại đây (không bắt buộc)...';

  @override
  String get yourSessionTitle => 'Chi tiết đặt lịch';

  @override
  String yourSessionFocus(String notes) {
    return 'Trọng tâm: $notes';
  }

  @override
  String get yourSessionBookingFor => 'Đặt cho';

  @override
  String get yourSessionAnotherPerson => 'người khác';

  @override
  String get yourSessionPayment => 'Thanh toán';

  @override
  String get yourSessionCancel => 'Hủy';

  @override
  String get profileTitle => 'Hồ sơ';

  @override
  String get profileMyEarnings => 'Thu nhập của tôi';

  @override
  String get profileFavorite => 'Yêu thích';

  @override
  String get profilePayment => 'Thanh toán';

  @override
  String get profilePrivate => 'Riêng tư';

  @override
  String get profileSettings => 'Cài đặt';

  @override
  String get profileHelps => 'Trợ giúp';

  @override
  String get profileLogOut => 'Đăng xuất';

  @override
  String get updateFullName => 'Họ và tên';

  @override
  String get updatePhoneNumber => 'Số điện thoại';

  @override
  String get profileEditTitle => 'Chỉnh sửa hồ sơ';

  @override
  String get profileEditTooltip => 'Chỉnh sửa hồ sơ';

  @override
  String get profileUnknownUser => 'Người dùng OnTrain';

  @override
  String get profilePhoneNotSet => 'Chưa cập nhật số điện thoại';

  @override
  String get profileDateNotSet => 'Chưa cập nhật';

  @override
  String get profileSave => 'Lưu thay đổi';

  @override
  String get profileSaveField => 'Lưu';

  @override
  String get profileSaved => 'Đã cập nhật hồ sơ';

  @override
  String get profileNameRequired => 'Vui lòng nhập họ và tên';

  @override
  String get profileGenderLabel => 'Giới tính';

  @override
  String get profileGenderUnset => 'Chưa chọn';

  @override
  String get profileChangeAvatar => 'Đổi ảnh đại diện';

  @override
  String get avatarUploaded => 'Đã cập nhật ảnh đại diện';

  @override
  String get avatarUploadFailed => 'Không thể cập nhật ảnh đại diện';

  @override
  String get specialtiesTitle => 'Chuyên môn';

  @override
  String get specialtiesSearchHint => 'Tìm kiếm chuyên môn...';

  @override
  String get specialtiesBrowse => 'Duyệt danh mục';

  @override
  String get specialtiesBackHome => 'Về trang chủ';

  @override
  String get specialtyWeightLossTitle => 'Giảm cân';

  @override
  String get specialtyWeightLossDesc =>
      'Chương trình tập trung đốt mỡ và giảm cân lành mạnh.';

  @override
  String get specialtyBodybuildingTitle => 'Thể hình';

  @override
  String get specialtyBodybuildingDesc =>
      'Tăng cơ và rèn luyện sức mạnh để có vóc dáng đỉnh cao.';

  @override
  String get specialtyYogaTitle => 'Yoga & Dẻo dai';

  @override
  String get specialtyYogaDesc =>
      'Cải thiện biên độ vận động và tìm sự cân bằng tinh thần.';

  @override
  String get specialtyCardioTitle => 'Cardio & HIIT';

  @override
  String get specialtyCardioDesc =>
      'Bài tập ngắt quãng cường độ cao giúp tăng cường sức khỏe tim mạch.';

  @override
  String get specialtyNutritionTitle => 'Tư vấn dinh dưỡng';

  @override
  String get specialtyNutritionDesc =>
      'Thực đơn cá nhân hóa và hướng dẫn chế độ ăn uống.';

  @override
  String get specialtyRehabTitle => 'Phục hồi chức năng';

  @override
  String get specialtyRehabDesc =>
      'Phục hồi sau chấn thương bằng các bài tập chỉnh sửa chuyên biệt.';

  @override
  String get earningsTitle => 'Thu nhập';

  @override
  String get earningsAvailableBalance => 'Số dư khả dụng';

  @override
  String get earningsPending => 'Đang chờ';

  @override
  String get earningsPaidOut => 'Đã chi trả';

  @override
  String get earningsRequestPayout => 'Yêu cầu rút tiền';

  @override
  String earningsMinimumHint(String min, String available) {
    return 'Số tiền rút tối thiểu: $min VND. Số dư khả dụng của bạn: $available VND';
  }

  @override
  String get earningsHistory => 'Lịch sử thu nhập';

  @override
  String get earningsEmpty => 'Chưa có thu nhập nào';

  @override
  String get payoutHistory => 'Lịch sử rút tiền';

  @override
  String get payoutsEmpty => 'Chưa có yêu cầu rút tiền nào';

  @override
  String get earningsError => 'Lỗi tải thu nhập';

  @override
  String earningsBookingRef(String id) {
    return 'Đặt lịch: $id...';
  }

  @override
  String earningsGross(String amount) {
    return 'Tổng: $amount VND';
  }

  @override
  String earningsNet(String amount) {
    return 'Thực nhận: $amount VND';
  }

  @override
  String payoutRequested(String date) {
    return 'Yêu cầu: $date';
  }

  @override
  String payoutProcessed(String date) {
    return 'Đã xử lý: $date';
  }

  @override
  String payoutFailed(String reason) {
    return 'Thất bại: $reason';
  }

  @override
  String payoutDialogAvailable(String amount) {
    return 'Khả dụng: $amount VND';
  }

  @override
  String payoutDialogMin(String amount) {
    return 'Tối thiểu: $amount VND';
  }

  @override
  String get payoutDialogDescription =>
      'Toàn bộ số dư khả dụng sẽ được yêu cầu và chuyển vào tài khoản ngân hàng đã lưu trong hồ sơ PT của bạn.';

  @override
  String get payoutDialogRequest => 'Gửi yêu cầu';

  @override
  String get earningsStatusPending => 'Đang chờ';

  @override
  String get earningsStatusReleased => 'Đã giải ngân';

  @override
  String get earningsStatusPaidOut => 'Đã chi trả';

  @override
  String get payoutStatusPending => 'Đang chờ';

  @override
  String get payoutStatusProcessing => 'Đang xử lý';

  @override
  String get payoutStatusCompleted => 'Hoàn tất';

  @override
  String get payoutStatusFailed => 'Thất bại';

  @override
  String get payoutStatusCancelled => 'Đã hủy';

  @override
  String get bookingStatusPending => 'Đang chờ';

  @override
  String get bookingStatusConfirmed => 'Đã xác nhận';

  @override
  String get bookingStatusInProgress => 'Đang diễn ra';

  @override
  String get bookingStatusCompleted => 'Hoàn thành';

  @override
  String get bookingStatusCancelledByClient => 'Khách hàng hủy';

  @override
  String get bookingStatusCancelledByPt => 'PT hủy';

  @override
  String get bookingStatusNoShowClient => 'Khách hàng vắng mặt';

  @override
  String get bookingStatusNoShowPt => 'PT vắng mặt';

  @override
  String get bookingStatusRefunded => 'Đã hoàn tiền';

  @override
  String get bookingStatusDisputed => 'Đang tranh chấp';

  @override
  String get bookingStatusExpired => 'Hết hạn';

  @override
  String get ptStatusDraft => 'Nháp';

  @override
  String get ptStatusPendingReview => 'Chờ duyệt';

  @override
  String get ptStatusActive => 'Đang hoạt động';

  @override
  String get ptStatusSuspended => 'Tạm khóa';

  @override
  String get ptStatusRejected => 'Từ chối';

  @override
  String get sessionStateBooked => 'Đã đặt';

  @override
  String get sessionStateCompleted => 'Hoàn thành';

  @override
  String get sessionStateCanceled => 'Đã hủy';

  @override
  String get roleClient => 'Khách hàng';

  @override
  String get rolePt => 'PT';

  @override
  String get roleAdmin => 'Quản trị';

  @override
  String get errorNoInternetConnection => 'Không có kết nối mạng';

  @override
  String get errorInvalidCredentials => 'Email hoặc mật khẩu sai';

  @override
  String get errorEmailNotConfirmed =>
      'Vui lòng xác nhận email trước khi đăng nhập';

  @override
  String get errorEmailAlreadyUsed => 'Email đã được sử dụng';

  @override
  String get errorWeakPassword => 'Mật khẩu quá yếu (tối thiểu 6 ký tự)';

  @override
  String get errorInvalidEmail => 'Email không hợp lệ';

  @override
  String get errorGeneric => 'Có lỗi xảy ra, thử lại sau';

  @override
  String get errorUserNotFound => 'Không tìm thấy người dùng';

  @override
  String get errorSignUpFailed => 'Đăng ký thất bại';

  @override
  String get errorSignOutFailed => 'Đăng xuất thất bại';

  @override
  String get errorNoUserSignedIn => 'Chưa đăng nhập';

  @override
  String get errorUserDataNotFound => 'Không tìm thấy dữ liệu người dùng';

  @override
  String get errorGetCurrentUserFailed => 'Không thể lấy thông tin người dùng';

  @override
  String get errorMissingCredentials => 'Vui lòng nhập email và mật khẩu';

  @override
  String get errorLoginRequiredToBook => 'Cần đăng nhập để đặt buổi tập';

  @override
  String get errorSlotNotFound => 'Không tìm thấy khung giờ';

  @override
  String get errorSlotUnavailable => 'Khung giờ không còn khả dụng';

  @override
  String get errorServicePackageNotFound =>
      'Không tìm thấy gói dịch vụ cho khung giờ';

  @override
  String get errorServicePackageRequired => 'Cần chọn gói dịch vụ';

  @override
  String get errorLoginRequired => 'Cần đăng nhập';

  @override
  String get errorLoginRequiredToCancel => 'Cần đăng nhập để hủy lịch hẹn';

  @override
  String get errorBookingNotFound => 'Không tìm thấy lịch hẹn';

  @override
  String get errorNotAllowedToCancel => 'Bạn không có quyền hủy lịch hẹn này';

  @override
  String get errorBookingCannotBeCancelled => 'Lịch hẹn này không thể hủy nữa';

  @override
  String get errorBelowMinimumPayout =>
      'Số dư khả dụng thấp hơn mức rút tối thiểu';

  @override
  String get errorBankDetailsMissing =>
      'Chưa cấu hình thông tin ngân hàng trong hồ sơ';

  @override
  String get errorPtNotAuthenticated => 'PT chưa đăng nhập';

  @override
  String get errorRequestPayoutFailed => 'Yêu cầu rút tiền thất bại';

  @override
  String errorMinimumPayoutAmount(String amount) {
    return 'Số tiền rút tối thiểu là $amount VND';
  }

  @override
  String errorFetchingEarnings(String error) {
    return 'Lỗi tải thu nhập: $error';
  }

  @override
  String get errorUserNotAuthenticated => 'Người dùng chưa đăng nhập';

  @override
  String get errorRatingRange => 'Đánh giá phải từ 1 đến 5 sao';

  @override
  String get errorSubmitReviewFailed => 'Gửi đánh giá thất bại';

  @override
  String get errorReviewAlreadyExists => 'Đánh giá cho lịch hẹn này đã tồn tại';

  @override
  String get errorLoadTrainersFailed => 'Không thể tải huấn luyện viên';

  @override
  String get errorSearchTrainersFailed => 'Không thể tìm kiếm huấn luyện viên';

  @override
  String get errorUpdateFavoriteFailed => 'Không thể cập nhật yêu thích';

  @override
  String get errorLoadFavoritesFailed => 'Không thể tải danh sách yêu thích';

  @override
  String get errorSignInToFavorite =>
      'Đăng nhập để lưu huấn luyện viên yêu thích';
}
