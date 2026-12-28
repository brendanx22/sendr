/// Single place for user-facing copy in the onboarding and KYC flows.
/// Feature screens should reference these instead of inline literals.
abstract final class AppStrings {
  // Country selection
  static const countryTitle = 'Where are you sending from?';
  static const countrySubtitle =
      'This sets your currency, ID options and limits.';
  static const countrySearchHint = 'Search countries';
  static const countryComingSoon = 'Coming soon';
  static const countryWaitlistTitle = "We're not in {country} yet";
  static const countryWaitlistBody = 'Join the waitlist';
  static const countryWaitlistEmailHint = 'Email address';
  static const countryWaitlistSubmit = 'Join waitlist';
  static const countryWaitlistSuccess =
      "You're on the list — we'll let you know when we launch.";

  // OTP
  static const otpTitle = 'Enter the 6-digit code';
  static String otpSentTo(String maskedPhone) =>
      'We sent a code to $maskedPhone';
  static const otpEditNumber = 'Edit number';
  static const otpWrongCode = "That code isn't right.";
  static String otpAttemptsLeft(int n) => '$n attempts left.';
  static const otpLocked = 'Too many attempts. Try again later.';
  static const otpExpired = 'This code has expired';
  static const otpResend = 'Resend code';
  static String otpResendIn(int seconds) => 'Resend code in 0:$seconds';
  static const otpTooManyResends = 'Too many requests, try again later';
  static const otpOffline = "You're offline. Check your connection.";
  static const otpRetry = 'Retry';

  // PIN
  static const pinCreateTitle = 'Create your PIN';
  static const pinConfirmTitle = 'Confirm your PIN';
  static const pinInfo =
      "You'll use this PIN to open SendR and approve transfers.";
  static const pinWeak = "Choose a PIN that's harder to guess.";
  static const pinMismatch = "PINs don't match";
  static const pinMismatchReturn = 'Start again';

  // Biometric
  static const biometricTitle = 'Unlock faster next time';
  static const biometricBody =
      'Use Face ID or fingerprint instead of your PIN.';
  static const biometricEnable = 'Enable';
  static const biometricSkip = 'Skip for now';

  // Personal details
  static const detailsStepOf = 'Step {step} of {total}';
  static const detailsIdentityTitle = 'About you';
  static const detailsAddressTitle = 'Your address';
  static const detailsConfirmTitle = 'Confirm details';
  static const detailsFirstName = 'First name';
  static const detailsLastName = 'Last name';
  static const detailsLastNameHelper = 'As shown on your ID';
  static const detailsDob = 'Date of birth';
  static const detailsNationality = 'Nationality';
  static const detailsResidence = 'Country of residence';
  static const detailsAddressLookup = 'Find address';
  static const detailsConfirmCheckbox =
      'I confirm these details are correct and match my ID';
  static String detailsUnderAge(int minAge) =>
      'You must be $minAge or older to use SendR.';
  static const detailsEdit = 'Edit';

  // KYC
  static const kycDocumentTitle = 'Choose a document to verify';
  static const kycDocumentPrivacy =
      'Your ID is encrypted and only used to verify who you are.';
  static const kycCaptureInstruction = 'Fit your {document} inside the frame';
  static const kycSelfieInstruction = 'Look straight at the camera';
  static const kycSelfieLiveness = 'Turn your head slowly';
  static const kycReviewTitle = 'Check your captures';
  static const kycRetake = 'Retake';
  static const kycSubmit = 'Submit for verification';
  static const kycUploadingTitle = 'Uploading your documents';
  static const kycUploadFailed = 'Upload failed. Check your connection.';
  static const kycUploadRetry = 'Retry';
  static const kycPendingTitle = "We're checking your details";
  static const kycPendingBody =
      "You can leave this screen. We'll notify you when you're done.";
  static const kycPendingExplore = 'Explore the app';
  static const kycPendingHelp = 'Need help?';
  static const kycApprovedTitle = "You're verified";
  static const kycRejectedTitle = "We couldn't verify you";
  static const kycNeedsInfoTitle = 'We need a bit more';
  static const kycTryAgain = 'Try again';
  static const kycContactSupport = 'Contact support';
  static const kycSendMoney = 'Send money';
  static const kycGoHome = 'Go to home';

  // Send flow
  static const sendTitle = 'Send money';
  static const sendYouSend = 'You send';
  static const sendTheyReceive = 'They receive';
  static const sendReceiveTo = 'Send to';
  static const sendComingSoonCorridor = 'Coming soon';
  static const sendRateLocked = 'Rate locked for {time}';
  static const sendRateUpdated = 'Rate updated';
  static const sendFee = 'Fee';
  static const sendTotalToPay = 'Total to pay';
  static const sendExchangeRate = 'Exchange rate';
  static const sendEstimatedArrival = 'Estimated arrival';
  static const sendContinue = 'Continue';
  static const sendRecipientTitle = 'Who are you sending to?';
  static const sendAddRecipient = 'Add new recipient';
  static const sendEmptyRecipients = 'Add your first recipient';
  static const sendPaymentTitle = 'Payment method';
  static const sendReviewTitle = 'Review your transfer';
  static const sendConfirmTitle = 'Confirm transfer';
  static const sendProcessingTitle = 'Sending your money';
  static const sendResultSuccessTitle = 'Money on its way';
  static const sendResultFailureTitle = "We couldn't send this";
  static const sendDone = 'Done';
  static const sendTrackTransfer = 'Track transfer';
  static const sendAgain = 'Send again';
  static const sendPurposeLabel = 'Purpose of transfer';
  static const sendSourceOfFunds = 'Source of funds';
  static const sendRateExpiredTitle = 'The rate has expired';
  static const sendRateExpiredBody = 'Get a new rate to continue.';
  static const sendGetNewRate = 'Get new rate';
  static const sendTerms = 'By continuing you accept our transfer terms';
  static const sendEdit = 'Edit';
  static const sendShareReceipt = 'Share receipt';
  static const sendNeedHelp = 'Need help?';
  static const sendVerifyToSend = 'Verify your identity to send money';
  static const sendDailyLimitHint = 'Increase my limit';
  static String sendConfirmButton(String total) => 'Confirm and send $total';
}
