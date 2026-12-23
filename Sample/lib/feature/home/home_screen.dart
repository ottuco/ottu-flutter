import 'dart:io';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ottu_flutter_checkout/ottu_flutter_checkout.dart' as checkout;
import 'package:ottu_flutter_checkout_sample/api/model/pg_codes.dart';
import 'package:ottu_flutter_checkout_sample/feature/home/home_screen_cubit.dart';
import 'package:ottu_flutter_checkout_sample/feature/home/home_screen_state.dart';

const oneDotPattern = r'^\d+(\.)?(\d{1,2})?$';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController amountEditingController;
  late TextEditingController currencyCodeEditingController;
  late TextEditingController merchantIdEditingController;
  late TextEditingController apiKeyEditingController;
  late TextEditingController customerIdEditingController;
  late TextEditingController phoneNumberEditingController;
  late TextEditingController emailEditingController;
  late TextEditingController cardExpiryTimeController;
  late TextEditingController paymentsListItemCountController;
  late TextEditingController defaultSelectedPaymentController;
  late TextEditingController languageController;
  late TextEditingController sessionIdController;

  @override
  void initState() {
    super.initState();
    final state = context.read<HomeScreenCubit>().state;
    amountEditingController = TextEditingController(text: state.amount);
    currencyCodeEditingController = TextEditingController(text: state.currencyCode);
    merchantIdEditingController = TextEditingController(text: state.merchantId);
    apiKeyEditingController = TextEditingController(text: state.apiKey);
    customerIdEditingController = TextEditingController(text: state.customerId);
    phoneNumberEditingController = TextEditingController(text: state.phoneNumber);
    emailEditingController = TextEditingController(text: state.email);
    cardExpiryTimeController = TextEditingController(text: state.cardExpiryTime);
    paymentsListItemCountController = TextEditingController(text: state.paymentsListItemCount);
    defaultSelectedPaymentController = TextEditingController(text: state.defaultSelectedPayment);
    languageController = TextEditingController(text: state.language);
    sessionIdController = TextEditingController(text: state.sessionId);
  }

  @override
  Widget build(BuildContext context) {
    final oneDotRegExp = RegExp(oneDotPattern);
    String initialLanguage = Platform.localeName.split("_")[0];
    initialLanguage =
        defaultLanguages.firstWhereOrNull((l) => l == initialLanguage) ?? defaultLanguages[0];

    return Scaffold(
      appBar: AppBar(title: const Text('Customer App Form'), actions: <Widget>[]),
      body: BlocListener<HomeScreenCubit, HomeScreenState>(
        listenWhen: (previous, current) =>
            previous.sessionId != current.sessionId ||
            previous.hasSessionLoaded != current.hasSessionLoaded ||
            previous.sessionErrorMessage != current.sessionErrorMessage,
        listener: (context, state) {
          // Show a fetched session in the box, and empty the box when the session is cleared.
          final sessionId = state.sessionId ?? '';
          if (sessionIdController.text.trim() != sessionId) {
            sessionIdController.text = sessionId;
          }
          if (state.sessionErrorMessage?.isNotEmpty == true) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                duration: const Duration(seconds: 4),
                content: Text(state.sessionErrorMessage!),
              ),
            );
            return;
          }
          if (!state.hasSessionLoaded) {
            return;
          }
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              duration: Duration(seconds: 1),
              content: Text('Session has been loaded!'),
            ),
          );
        },
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: BlocBuilder<HomeScreenCubit, HomeScreenState>(
              builder: (context, state) {
                return Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DropdownMenu<String>(
                        initialSelection: initialLanguage,
                        controller: languageController,
                        requestFocusOnTap: true,
                        label: const Text('Language'),
                        expandedInsets: EdgeInsets.zero,
                        onSelected: (String? lang) {
                          context.read<HomeScreenCubit>().onLanguageChanged(lang);
                        },
                        dropdownMenuEntries: defaultLanguages.map<DropdownMenuEntry<String>>((
                          String lang,
                        ) {
                          return DropdownMenuEntry<String>(value: lang, label: lang);
                        }).toList(),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: amountEditingController,
                        onChanged: (text) {
                          context.read<HomeScreenCubit>().onAmountChanged(text);
                        },
                        decoration: const InputDecoration(
                          border: UnderlineInputBorder(),
                          labelText: 'Amount',
                        ),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            oneDotRegExp,
                            replacementString: amountEditingController.text,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: currencyCodeEditingController,
                        onChanged: (text) {
                          context.read<HomeScreenCubit>().onCurrencyCodeChanged(text);
                        },
                        decoration: const InputDecoration(
                          border: UnderlineInputBorder(),
                          labelText: 'Currency Code',
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: merchantIdEditingController,
                        onChanged: (text) {
                          context.read<HomeScreenCubit>().onMerchantIdChanged(text);
                        },
                        decoration: const InputDecoration(
                          border: UnderlineInputBorder(),
                          labelText: 'Merchant ID',
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: apiKeyEditingController,
                        onChanged: (text) {
                          context.read<HomeScreenCubit>().onApiKeyChanged(text);
                        },
                        decoration: const InputDecoration(
                          border: UnderlineInputBorder(),
                          labelText: 'API Key',
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: customerIdEditingController,
                        onChanged: (text) {
                          context.read<HomeScreenCubit>().onCustomerIdChanged(text);
                        },
                        decoration: const InputDecoration(
                          border: UnderlineInputBorder(),
                          labelText: 'Customer ID',
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: phoneNumberEditingController,
                        onChanged: (text) {
                          context.read<HomeScreenCubit>().onPhoneNumberChanged(text);
                        },
                        decoration: const InputDecoration(
                          border: UnderlineInputBorder(),
                          labelText: 'Phone Number',
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: emailEditingController,
                        onChanged: (text) {
                          context.read<HomeScreenCubit>().onEmailChanged(text);
                        },
                        decoration: const InputDecoration(
                          border: UnderlineInputBorder(),
                          labelText: 'Email',
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: cardExpiryTimeController,
                        onChanged: (text) {
                          context.read<HomeScreenCubit>().onCardExpiryTimeChanged(text);
                        },
                        maxLength: 3,
                        keyboardType: TextInputType.number,
                        inputFormatters: <TextInputFormatter>[
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        validator: (value) {
                          if (value != null && (int.tryParse(value) ?? 0) > 365) {
                            return 'Date rage is bigger than 365';
                          }
                          return null;
                        },
                        decoration: const InputDecoration(
                          border: UnderlineInputBorder(),
                          labelText: 'Card Expiry Time (day(s))',
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: defaultSelectedPaymentController,
                        onChanged: (text) {
                          context.read<HomeScreenCubit>().onDefaultSelectedPaymentChanged(text);
                        },
                        maxLength: 96,
                        keyboardType: TextInputType.text,
                        decoration: const InputDecoration(
                          border: UnderlineInputBorder(),
                          labelText: 'Default selected payment',
                        ),
                      ),
                      const SizedBox(height: 24),
                      Divider(height: 2, thickness: 3),
                      Row(
                        children: [
                          Checkbox(
                            checkColor: Colors.red,
                            value: state.failPaymentValidation ?? false,
                            onChanged: (bool? value) {
                              context.read<HomeScreenCubit>().onFailPaymentValidation(value);
                            },
                          ),
                          Text('Fail payment validation', style: TextStyle(color: Colors.red)),
                        ],
                      ),
                      Row(
                        children: [
                          Checkbox(
                            checkColor: Colors.white,
                            value: state.isSplitPayButton,
                            onChanged: (bool? value) {
                              context.read<HomeScreenCubit>().onSplitPayButton(value);
                            },
                          ),
                          Text('Split Pay Button'),
                        ],
                      ),
                      Row(
                        children: [
                          Checkbox(
                            checkColor: Colors.white,
                            value: state.showPaymentDetails,
                            onChanged: (bool? value) {
                              context.read<HomeScreenCubit>().onShowPaymentDetailsChecked(
                                value ?? false,
                              );
                            },
                          ),
                          const Text('Show payment details'),
                        ],
                      ),
                      Row(
                        children: [
                          Checkbox(
                            checkColor: Colors.white,
                            value: state.preloadPayload ?? false,
                            onChanged: (bool? value) {
                              context.read<HomeScreenCubit>().onPreloadPayloadChecked(value);
                            },
                          ),
                          const Text('Preload payload'),
                        ],
                      ),
                      Row(
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 18.0),
                            child: Checkbox(
                              checkColor: Colors.white,
                              value:
                                  state.paymentOptionsDisplayMode ==
                                  checkout.PaymentOptionsDisplayMode.LIST,
                              onChanged: (bool? value) {
                                context.read<HomeScreenCubit>().onShowPaymentOptionsListChange(
                                  value,
                                );
                              },
                            ),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 18.0),
                              child: const Text('Show payment options list'),
                            ),
                          ),
                          SizedBox(
                            width: 120,
                            child: TextFormField(
                              controller: paymentsListItemCountController,
                              maxLength: 2,
                              enabled:
                                  state.paymentOptionsDisplayMode ==
                                  checkout.PaymentOptionsDisplayMode.LIST,
                              onChanged: (text) {
                                context.read<HomeScreenCubit>().onPaymentsListItemCountChange(text);
                              },
                              decoration: const InputDecoration(
                                counterText: "",
                                border: UnderlineInputBorder(),
                                labelText: 'Payment count',
                              ),
                              keyboardType: TextInputType.number,
                              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Checkbox(
                            checkColor: Colors.white,
                            value: state.isAutoDebit ?? false,
                            onChanged: (bool? value) {
                              context.read<HomeScreenCubit>().onAutoDebitChecked(value);
                            },
                          ),
                          const Text('Auto debit'),
                        ],
                      ),
                      Row(
                        children: [
                          Checkbox(
                            checkColor: Colors.white,
                            value: state.useCustomText,
                            onChanged: (bool? value) {
                              context.read<HomeScreenCubit>().onUseCustomTextChecked(value);
                            },
                          ),
                          const Text('Use custom text'),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Divider(height: 2, thickness: 3),
                      const Text('Payment methods:'),
                      Row(
                        children: [
                          Checkbox(
                            checkColor: Colors.white,
                            value: state.noForms ?? false,
                            onChanged: (bool? value) {
                              context.read<HomeScreenCubit>().onNoFormsChecked(value);
                            },
                          ),
                          const Text('No forms of payment'),
                        ],
                      ),
                      if (context.read<HomeScreenCubit>().hasNativePaymentAllowed())
                        _nativePayMethod(formsOfPayment: state.formsOfPaymentChecked ?? {}),
                      Row(
                        children: [
                          paymentMethodCheckbox(
                            state.formsOfPaymentChecked,
                            checkout.FormsOfPayment.redirect,
                            context,
                          ),
                          const Text('Redirect'),
                        ],
                      ),
                      Row(
                        children: [
                          paymentMethodCheckbox(
                            state.formsOfPaymentChecked,
                            checkout.FormsOfPayment.flex,
                            context,
                          ),
                          const Text('Flex'),
                        ],
                      ),
                      Row(
                        children: [
                          paymentMethodCheckbox(
                            state.formsOfPaymentChecked,
                            checkout.FormsOfPayment.stcPay,
                            context,
                          ),
                          const Text('Stc Pay'),
                        ],
                      ),
                      Row(
                        children: [
                          paymentMethodCheckbox(
                            state.formsOfPaymentChecked,
                            checkout.FormsOfPayment.tokenPay,
                            context,
                          ),
                          const Text('Token Pay'),
                        ],
                      ),
                      Row(
                        children: [
                          paymentMethodCheckbox(
                            state.formsOfPaymentChecked,
                            checkout.FormsOfPayment.cardOnSite,
                            context,
                          ),
                          const Text('CardOnsite'),
                        ],
                      ),
                      const SizedBox(height: 24),
                      const Text('Pg Codes:'),
                      Divider(height: 2, thickness: 3),
                      Wrap(
                        spacing: 8.0,
                        runSpacing: 4.0,
                        children: [
                          for (PGCode code in pgPlatformCodes())
                            pgCodeCheckbox(state.pgCodesChecked, code, context),
                        ],
                      ),
                      const SizedBox(height: 26),
                      ElevatedButton(
                        onPressed: () {
                          FocusManager.instance.primaryFocus?.unfocus();
                          context.read<HomeScreenCubit>().onThemeCustomization();
                        },
                        child: const Text("Theme customization"),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () {
                          FocusManager.instance.primaryFocus?.unfocus();
                          if (_formKey.currentState?.validate() == true) {
                            context.read<HomeScreenCubit>().getSessionId(
                              merchantId: merchantIdEditingController.text,
                              apiKey: apiKeyEditingController.text,
                            );
                          }
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (state.isSessionLoading) ...[
                              const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                              const SizedBox(width: 8),
                            ],
                            const Text("Get Session Id"),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: sessionIdController,
                        onChanged: (text) {
                          context.read<HomeScreenCubit>().onSessionIdChanged(text);
                        },
                        autocorrect: false,
                        enableSuggestions: false,
                        textInputAction: TextInputAction.done,
                        decoration: const InputDecoration(
                          border: UnderlineInputBorder(),
                          labelText: 'Session ID (paste one, or use Get Session Id)',
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: state.sessionId?.isNotEmpty == true
                            ? () {
                                FocusManager.instance.primaryFocus?.unfocus();
                                context.read<HomeScreenCubit>().onPay();
                              }
                            : null,
                        child: const Text("Pay"),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Checkbox paymentMethodCheckbox(
    Map<checkout.FormsOfPayment, bool>? payments,
    checkout.FormsOfPayment key,
    BuildContext context,
  ) {
    return Checkbox(
      checkColor: Colors.white,
      value: payments?[key] ?? false,
      onChanged: (bool? value) {
        context.read<HomeScreenCubit>().onFormsOfPaymentChecked(key, value ?? false);
      },
    );
  }

  Widget pgCodeCheckbox(Map<PGCode, bool>? pgCodes, PGCode pgCode, BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Checkbox(
          checkColor: Colors.white,
          value: pgCodes?[pgCode] ?? false,
          onChanged: (bool? value) {
            context.read<HomeScreenCubit>().onPgCodeChecked(pgCode, value ?? false);
          },
        ),
        Text(pgCode.code),
      ],
    );
  }

  Widget _nativePayMethod({Map<checkout.FormsOfPayment, bool> formsOfPayment = const {}}) {
    if (Platform.isAndroid) {
      return SizedBox.shrink();
    } else {
      return Row(
        children: [
          Checkbox(
            checkColor: Colors.white,
            value: formsOfPayment.containsKey(checkout.FormsOfPayment.applePay),
            onChanged: (bool? value) {
              context.read<HomeScreenCubit>().onFormsOfPaymentChecked(
                checkout.FormsOfPayment.applePay,
                value ?? false,
              );
            },
          ),
          Text(_nativePayMethodName()),
        ],
      );
    }
  }

  String _nativePayMethodName() {
    if (Platform.isAndroid) {
      return 'Google pay';
    } else if (Platform.isIOS) {
      return 'Apple pay';
    } else {
      return 'Native pay';
    }
  }
}

List<PGCode> pgPlatformCodes() {
  final List<PGCode> codes = List.from(PGCode.values);
  if (!(Platform.isIOS && kReleaseMode)) {
    codes.remove(PGCode.apple_pay);
  }
  return codes;
}
