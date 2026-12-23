import 'dart:io';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:logger/logger.dart';
import 'package:ottu_flutter_checkout_sample/api/model/api_error.dart';
import 'package:ottu_flutter_checkout/ottu_flutter_checkout.dart';
import 'package:ottu_flutter_checkout_sample/api/model/billing_address.dart';
import 'package:ottu_flutter_checkout_sample/api/model/branding_options_request.dart';
import 'package:ottu_flutter_checkout_sample/api/model/create_transaction_request.dart';
import 'package:ottu_flutter_checkout_sample/api/model/pg_codes.dart';
import 'package:ottu_flutter_checkout_sample/api/model/transaction_agreement.dart';
import 'package:ottu_flutter_checkout_sample/api/model/transaction_payment_type.dart';
import 'package:ottu_flutter_checkout_sample/api/ottu_api.dart';
import 'package:ottu_flutter_checkout_sample/feature/home/home_screen_state.dart';
import 'package:ottu_flutter_checkout_sample/main.dart';

const merchantId = String.fromEnvironment(
  'MERCHANT_ID',
  defaultValue: "add your merchant Id there",
);
const apiKey = String.fromEnvironment('API_KEY', defaultValue: "add your Api key there");
const customerId = "john2";
const currencyCode = "KWD";
const transactionType = "e_commerce";
const customerFirstName = "John";
const customerLastName = "Smith";
const customerEmail = "john1@some.mail";
const billingCountry = "KW";
const billingCity = "Kuwait City";

//    const customerPhone = "966557877988"
const _customerPhone = "99459272";

const defaultLanguages = ["en", "ar"];

final class HomeScreenStateStore {
  HomeScreenState? state;
}

class HomeScreenCubit extends Cubit<HomeScreenState> {
  final GoRouter _navigator;
  final _logger = Logger();
  final OttuApi _api;
  final ThemeModeNotifierHolder _themeModeNotifier;
  final HomeScreenStateStore _stateStore;

  HomeScreenCubit({
    required GoRouter navigator,
    required ThemeModeNotifierHolder themeModeNotifier,
    required OttuApi api,
    required HomeScreenStateStore stateStore,
  }) : _navigator = navigator,
       _themeModeNotifier = themeModeNotifier,
       _api = api,
       _stateStore = stateStore,
       super(stateStore.state ?? _initialState()) {
    final nativePayment = _nativePaymentMethod();
    if (hasNativePaymentAllowed() && nativePayment != null) {
      final fopList = Map<FormsOfPayment, bool>.of(state.formsOfPaymentChecked ?? {});
      fopList[nativePayment] = true;
      emit(state.copyWith(formsOfPaymentChecked: fopList));
    }
  }

  @override
  void onChange(Change<HomeScreenState> change) {
    super.onChange(change);
    _stateStore.state = change.nextState;
  }

  void getSessionId({required String merchantId, required String apiKey}) async {
    _logger.d("getSessionId");
    emit(
      state.copyWith(
        sessionId: null,
        hasSessionLoaded: false,
        isSessionLoading: true,
        sessionErrorMessage: null,
      ),
    );

    final language = state.language ?? Platform.localeName.split("_")[0];

    final cardExpiryTime = state.cardExpiryTime?.isNotEmpty == true
        ? int.tryParse(state.cardExpiryTime!)
        : null;
    final amount = state.amount != null ? double.tryParse(state.amount!)?.toString() : null;
    final request = CreateTransactionRequest(
      amount: amount ?? "0.0",
      currencyCode: state.currencyCode ?? "",
      pgCodes: _pgCodesNative(),
      type: transactionType,
      customerId: state.customerId?.isNotEmpty == true ? state.customerId : null,
      customerPhone: state.phoneNumber,
      includeSdkSetupPreload: state.preloadPayload ?? false,
      language: language,
      customerFirstName: customerFirstName,
      customerLastName: customerLastName,
      customerEmail: state.email,
      billingAddress: BillingAddress(
        country: billingCountry,
        city: billingCity,
        line1: "something",
      ),
      cardAcceptanceCriteria: cardExpiryTime != null
          ? CardAcceptanceCriteria(minExpiryTime: cardExpiryTime)
          : null,
      paymentType: state.isAutoDebit == true ? TransactionPaymentType.autoDebit : null,
      agreement: state.isAutoDebit == true ? TransactionAgreement.defaultAgreement() : null,
      brandingOptions: _brandingOptions(),
    );

    final result = await _api.getSessionId(
      merchantId: merchantId,
      request: request,
      apiKey: apiKey,
      language: language,
    );
    result.onResult(
      success: (sessionResponse) {
        _logger.d("getSessionId, session: ${sessionResponse.sessionId}");
        emit(
          state.copyWith(
            sessionId: sessionResponse.sessionId,
            hasSessionLoaded: true,
            isSessionLoading: false,
            apiTransactionDetails: sessionResponse.transactionDetails,
          ),
        );
      },
      error: (error) {
        final message = error is ApiError
            ? error.message
            : 'Unable to create a checkout session. Check the form and try again.';
        emit(state.copyWith(isSessionLoading: false, sessionErrorMessage: message));
      },
    );
  }

  void onFormsOfPaymentChecked(FormsOfPayment key, bool isChecked) {
    final payments = Map<FormsOfPayment, bool>.of(state.formsOfPaymentChecked ?? {});
    payments[key] = isChecked;
    emit(
      state.copyWith(formsOfPaymentChecked: Map.from(payments), noForms: isChecked ? false : null),
    );
  }

  void onPgCodeChecked(PGCode pgCode, bool isChecked) {
    final codes = Map<PGCode, bool>.of(state.pgCodesChecked ?? {});
    codes[pgCode] = isChecked;
    emit(state.copyWith(pgCodesChecked: Map.from(codes)));
  }

  void onShowPaymentDetailsChecked(bool isChecked) async {
    emit(state.copyWith(showPaymentDetails: isChecked));
  }

  void onNoFormsChecked(bool? isChecked) async {
    emit(
      state.copyWith(
        noForms: isChecked,
        formsOfPaymentChecked: isChecked == true ? Map.from({}) : null,
      ),
    );
  }

  void onPreloadPayloadChecked(bool? isChecked) async {
    emit(state.copyWith(preloadPayload: isChecked));
  }

  void onAutoDebitChecked(bool? isChecked) {
    emit(state.copyWith(isAutoDebit: isChecked));
  }

  void onUseCustomTextChecked(bool? isChecked) {
    emit(state.copyWith(useCustomText: isChecked));
  }

  void onAmountChanged(String amount) async {
    emit(state.copyWith(amount: amount));
  }

  void onCurrencyCodeChanged(String code) async {
    emit(state.copyWith(currencyCode: code));
  }

  void onPhoneNumberChanged(String number) async {
    emit(state.copyWith(phoneNumber: number));
  }

  void onEmailChanged(String number) async {
    emit(state.copyWith(email: number));
  }

  void onCardExpiryTimeChanged(String time) async {
    emit(state.copyWith(cardExpiryTime: time));
  }

  void onDefaultSelectedPaymentChanged(String payment) async {
    emit(state.copyWith(defaultSelectedPayment: payment));
  }

  void onCustomerIdChanged(String customerId) async {
    emit(state.copyWith(customerId: customerId));
  }

  void onMerchantIdChanged(String merchantId) {
    emit(state.copyWith(merchantId: merchantId));
  }

  void onApiKeyChanged(String apiKey) {
    emit(state.copyWith(apiKey: apiKey));
  }

  void onPaymentsListItemCountChange(String count) {
    emit(state.copyWith(paymentsListItemCount: count));
  }

  void onShowPaymentOptionsListChange(bool? isChecked) {
    emit(
      state.copyWith(
        paymentOptionsDisplayMode: isChecked == true
            ? PaymentOptionsDisplayMode.LIST
            : PaymentOptionsDisplayMode.BOTTOM_SHEET,
      ),
    );
  }

  void onFailPaymentValidation(bool? isChecked) {
    emit(state.copyWith(failPaymentValidation: isChecked == true));
  }

  void onSplitPayButton(bool? isChecked) {
    emit(state.copyWith(isSplitPayButton: isChecked == true));
  }

  /// A session can also be created elsewhere and pasted in. It has no preload payload,
  /// so the SDK fetches the session details itself.
  void onSessionIdChanged(String text) {
    final sessionId = text.trim();
    if (sessionId == (state.sessionId ?? '')) return;
    emit(
      state.copyWith(
        sessionId: sessionId.isEmpty ? null : sessionId,
        hasSessionLoaded: false,
        apiTransactionDetails: null,
        sessionErrorMessage: null,
      ),
    );
  }

  void clearSession() {
    if (isClosed) return;
    emit(
      state.copyWith(
        sessionId: null,
        hasSessionLoaded: false,
        isSessionLoading: false,
        apiTransactionDetails: null,
        sessionErrorMessage: null,
      ),
    );
  }

  void onPay() async {
    if (state.sessionId?.isNotEmpty != true) return;
    _logger.d("onPay");
    final amount = state.amount != null ? double.tryParse(state.amount!) ?? 0.1 : 0.1;
    final paymentsListItemCount = int.tryParse(state.paymentsListItemCount) ?? 0;
    final formOfPayments = state.formsOfPaymentChecked?.entries
        .where((entry) => entry.value)
        .map((entry) => entry.key)
        .toList();

    final displaySettings = PaymentOptionsDisplaySettings(
      mode: state.paymentOptionsDisplayMode ?? PaymentOptionsDisplayMode.BOTTOM_SHEET,
      visibleItemsCount: paymentsListItemCount,
      defaultSelectedPgCode: state.defaultSelectedPayment,
    );

    final args = CheckoutArguments(
      merchantId: state.merchantId.trim(),
      apiKey: state.apiKey.trim(),
      sessionId: state.sessionId ?? "",
      amount: amount,
      showPaymentDetails: state.showPaymentDetails,
      paymentOptionsDisplaySettings: displaySettings,
      setupPreload: state.preloadPayload == true ? state.apiTransactionDetails : null,
      formsOfPayment: formOfPayments?.isNotEmpty == true ? formOfPayments : null,
      theme: _themeModeNotifier.themeNotifier.value,
      payButtonText: state.useCustomText == true
          ? PayButtonText(en: "Checkout", ar: "الدفع")
          : null,
      isSplitPayButton: state.isSplitPayButton,
    );
    _navigator.push(
      "/checkout",
      extra: {
        "args": args,
        "onCheckoutCompleted": clearSession,
        "failPaymentValidation": state.failPaymentValidation ?? false,
      },
    );
  }

  void onThemeCustomization() async {
    _logger.d("onThemeCustomization");
    final theme = await _navigator.push<CheckoutTheme?>(
      "/theme_customization",
      extra: _themeModeNotifier.themeNotifier.value,
    );
    if (theme != null) {
      _themeModeNotifier.themeNotifier.value = theme;
    }
  }

  FormsOfPayment? _nativePaymentMethod() {
    if (Platform.isAndroid) {
      return FormsOfPayment.googlePay;
    } else if (Platform.isIOS && kReleaseMode) {
      return FormsOfPayment.applePay;
    }
    return null;
  }

  List<String> _pgCodesNative() {
    final codes =
        state.pgCodesChecked?.entries
            .where((entry) => entry.value)
            .map((entry) => entry.key.code)
            .toList() ??
        [];

    _logger.d("pgCodesNative, pg_codes: $codes");
    return codes;
  }

  bool hasNativePaymentAllowed() {
    if (Platform.isAndroid) {
      return false;
    } else if (Platform.isIOS && kReleaseMode) {
      return true;
    } else {
      return false;
    }
  }

  BrandingOptionsRequest? _brandingOptions() {
    if (state.pgCodesChecked == null || state.pgCodesChecked?.isEmpty == true) {
      return null;
    }

    final brandingOptionsRequest = BrandingOptionsRequest(paymentMethods: BrandingPaymentMethods());
    state.pgCodesChecked?.forEach((code, isSelected) {
      if (isSelected) {
        switch (code) {
          case PGCode.knet:
            brandingOptionsRequest.paymentMethods.knetStaging = BrandingOption(
              text: "Branding text for KNet",
              color: "#009DCC",
              fontWeight: 700,
            );
          case PGCode.mpgs:
            brandingOptionsRequest.paymentMethods.mpgs = BrandingOption(
              text: "Branding text for MPGS",
              color: "#92CC00",
              fontWeight: 400,
            );
          case PGCode.benefit:
          /* brandingOptionsRequest.paymentMethods.benefit = BrandingOption(
              text: "Branding text for Benefit",
              color: "#006400",
              fontWeight: 900,
            );*/
          case PGCode.benefitpay:
          /* brandingOptionsRequest.paymentMethods.benefitpay = BrandingOption(
              text: "Branding text for BenefitPay",
              color: "#48D1CC",
              fontWeight: 900,
            );*/
          case PGCode.stc_pay:
            brandingOptionsRequest.paymentMethods.stcPay = BrandingOption(
              text: "Branding text for STC",
              color: "#FF00FF",
              fontWeight: 600,
            );
          case PGCode.nbk_mpgs:
            brandingOptionsRequest.paymentMethods.nbkMpgs = BrandingOption(
              text: "Branding text for NBK",
              color: "#FFFF00",
              fontWeight: 600,
            );
          case PGCode.tamara:
            brandingOptionsRequest.paymentMethods.tamara = BrandingOption(
              text: "Branding text for Tamara",
              color: "#A52A2A",
              fontWeight: 600,
            );
          case PGCode.tabby:
            brandingOptionsRequest.paymentMethods.tabby = BrandingOption(
              text: "Branding text for Tabby",
              color: "#6A5ACD",
              fontWeight: 600,
            );
          case PGCode.cod:
            brandingOptionsRequest.paymentMethods.cod = BrandingOption(
              text: "Branding text for cod",
              color: "#92CC00",
              fontWeight: 400,
            );
          case PGCode.jamiawallet:
            brandingOptionsRequest.paymentMethods.jamiawallet = BrandingOption(
              text: "Branding text for jamia",
              color: "#708090",
              fontWeight: 700,
            );
          case PGCode.cs:
            brandingOptionsRequest.paymentMethods.cs = BrandingOption(
              text: "Branding text for cs",
              color: "#D2691E",
              fontWeight: 300,
            );
          case PGCode.tap_pg:
            brandingOptionsRequest.paymentMethods.tapPg = BrandingOption(
              text: "Branding text for Tap",
              color: "#808000",
              fontWeight: 500,
            );
          case PGCode.ottu_sdk:
            brandingOptionsRequest.paymentMethods.ottuSdk = BrandingOption(
              text: "Branding text for Ottu",
              color: "#2F4F4F",
              fontWeight: 300,
            );
          default:
        }
      }
    });

    return brandingOptionsRequest;
  }

  void onLanguageChanged(String? lang) {
    emit(state.copyWith(language: lang));
  }

  static HomeScreenState _initialState() {
    String initialLanguage = Platform.localeName.split("_")[0];
    initialLanguage =
        defaultLanguages.firstWhereOrNull((l) => l == initialLanguage) ?? defaultLanguages[0];

    return HomeScreenState(
      amount: "10",
      merchantId: merchantId,
      apiKey: apiKey,
      currencyCode: currencyCode,
      phoneNumber: _customerPhone,
      customerId: customerId,
      language: initialLanguage,
      email: customerEmail,
      formsOfPaymentChecked: {
        FormsOfPayment.redirect: true,
        FormsOfPayment.flex: true,
        FormsOfPayment.stcPay: true,
        FormsOfPayment.tokenPay: true,
        FormsOfPayment.cardOnSite: true,
      },
      pgCodesChecked: {
        PGCode.mpgs: true,
        PGCode.tap_pg: true,
        PGCode.knet: true,
        PGCode.benefit: false,
        PGCode.benefitpay: false,
        PGCode.stc_pay: true,
        PGCode.nbk_mpgs: true,
        //PGCode.urpay: true,
        PGCode.tamara: true,
        PGCode.tabby: true,
        PGCode.cod: true,
        PGCode.jamiawallet: true,
        PGCode.cs: true,
      },
    );
  }
}
