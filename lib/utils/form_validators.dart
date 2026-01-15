import 'package:flutter/services.dart';

class CreditCardValidators {
  // Card number validation
  static String? validateCardNumber(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Card number is required';
    }

    String cleaned = value.replaceAll(RegExp(r'\D'), '');

    if (cleaned.length < 13 || cleaned.length > 19) {
      return 'Card number must be 13-19 digits';
    }

    // Luhn algorithm validation
    if (!_isValidLuhn(cleaned)) {
      return 'Invalid card number';
    }

    return null;
  }

  // Cardholder name validation
  static String? validateCardHolderName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Cardholder name is required';
    }

    if (value.trim().length < 2) {
      return 'Name must be at least 2 characters';
    }

    if (value.trim().length > 50) {
      return 'Name must be less than 50 characters';
    }

    // Check for valid characters (letters, spaces, hyphens, apostrophes)
    if (!RegExp(r"^[a-zA-Z\s\-'\.]+$").hasMatch(value.trim())) {
      return 'Name contains invalid characters';
    }

    return null;
  }

  // Expiry date validation
  static String? validateExpiryDate(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Expiry date is required';
    }

    if (!RegExp(r'^\d{2}/\d{2}$').hasMatch(value)) {
      return 'Enter date in MM/YY format';
    }

    final parts = value.split('/');
    final month = int.tryParse(parts[0]);
    final year = int.tryParse(parts[1]);

    if (month == null || year == null) {
      return 'Invalid date format';
    }

    if (month < 1 || month > 12) {
      return 'Invalid month';
    }

    // Check if card is expired
    final now = DateTime.now();
    final cardExpiry = DateTime(2000 + year, month + 1, 0); // End of expiry month

    if (cardExpiry.isBefore(now)) {
      return 'Card has expired';
    }

    return null;
  }

  // CVV validation (optional field)
  static String? validateCVV(String? value, {bool isRequired = false}) {
    if (!isRequired && (value == null || value.trim().isEmpty)) {
      return null; // Optional field
    }

    if (value == null || value.trim().isEmpty) {
      return 'CVV is required';
    }

    String cleaned = value.replaceAll(RegExp(r'\D'), '');

    if (cleaned.length < 3 || cleaned.length > 4) {
      return 'CVV must be 3-4 digits';
    }

    return null;
  }

  // PIN validation (optional field)
  static String? validatePIN(String? value, {bool isRequired = false}) {
    if (!isRequired && (value == null || value.trim().isEmpty)) {
      return null; // Optional field
    }

    if (value == null || value.trim().isEmpty) {
      return 'PIN is required';
    }

    String cleaned = value.replaceAll(RegExp(r'\D'), '');

    if (cleaned.length != 4) {
      return 'PIN must be 4 digits';
    }

    return null;
  }

  // Bank name validation (now optional)
  static String? validateBankName(String? value, {bool isRequired = false}) {
    if (!isRequired && (value == null || value.trim().isEmpty)) {
      return null; // Optional field
    }

    if (value == null || value.trim().isEmpty) {
      return 'Bank name is required';
    }

    if (value.trim().length < 2) {
      return 'Bank name must be at least 2 characters';
    }

    if (value.trim().length > 50) {
      return 'Bank name must be less than 50 characters';
    }

    return null;
  }

  // Co-branded partner validation
  static String? validateCoBrandedPartner(String? value, {bool isRequired = false}) {
    if (!isRequired && (value == null || value.trim().isEmpty)) {
      return null;
    }

    if (value == null || value.trim().isEmpty) {
      return 'Partner name is required';
    }

    if (value.trim().length < 2) {
      return 'Partner name must be at least 2 characters';
    }

    if (value.trim().length > 50) {
      return 'Partner name must be less than 50 characters';
    }

    return null;
  }

  // Add-on parent card validation
  static String? validateAddOnParentCard(String? value, {bool isRequired = false}) {
    if (!isRequired && (value == null || value.trim().isEmpty)) {
      return null;
    }

    if (value == null || value.trim().isEmpty) {
      return 'Parent card name is required';
    }

    if (value.trim().length < 2) {
      return 'Parent card name must be at least 2 characters';
    }

    if (value.trim().length > 100) {
      return 'Parent card name must be less than 100 characters';
    }

    return null;
  }

  // Custom usage purpose validation
  static String? validateCustomUsagePurpose(String? value, {bool isRequired = false}) {
    if (!isRequired && (value == null || value.trim().isEmpty)) {
      return null;
    }

    if (value == null || value.trim().isEmpty) {
      return 'Custom purpose name is required';
    }

    if (value.trim().length < 2) {
      return 'Purpose name must be at least 2 characters';
    }

    if (value.trim().length > 30) {
      return 'Purpose name must be less than 30 characters';
    }

    return null;
  }

  // Credit limit validation
  static String? validateCreditLimit(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null; // Optional field
    }

    final amount = double.tryParse(value.replaceAll(',', ''));
    if (amount == null) {
      return 'Enter a valid amount';
    }

    if (amount <= 0) {
      return 'Credit limit must be greater than 0';
    }

    if (amount > 10000000) { // 1 crore
      return 'Credit limit seems too high';
    }

    return null;
  }

  // Annual charge validation
  static String? validateAnnualCharge(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null; // Optional field
    }

    final amount = double.tryParse(value.replaceAll(',', ''));
    if (amount == null) {
      return 'Enter a valid amount';
    }

    if (amount < 0) {
      return 'Amount cannot be negative';
    }

    if (amount > 1000000) { // 10 lakh
      return 'Amount seems too high';
    }

    return null;
  }

  // Reward points validation
  static String? validateRewardPoints(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null; // Optional field
    }

    // Handle percentage values
    String cleanValue = value.trim();
    if (cleanValue.endsWith('%')) {
      cleanValue = cleanValue.substring(0, cleanValue.length - 1);
    }

    final points = double.tryParse(cleanValue);
    if (points == null) {
      return 'Enter a valid number or percentage';
    }

    if (points <= 0) {
      return 'Value must be greater than 0';
    }

    if (points > 10000) {
      return 'Value seems too high';
    }

    return null;
  }

  // Rupees validation for reward points
  static String? validateRupees(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null; // Optional field
    }

    final rupees = int.tryParse(value.trim());
    if (rupees == null) {
      return 'Enter a valid amount';
    }

    if (rupees <= 0) {
      return 'Amount must be greater than 0';
    }

    if (rupees > 100000) {
      return 'Amount seems too high';
    }

    return null;
  }

  // Priority validation
  static String? validatePriority(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null; // Optional field, will default to 0
    }

    final priority = int.tryParse(value);
    if (priority == null) {
      return 'Enter a valid number';
    }

    if (priority < 0 || priority > 100) {
      return 'Priority must be between 0-100';
    }

    return null;
  }

  // Category name validation for accelerated rewards
  static String? validateCategoryName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Category name is required';
    }

    if (value.trim().length < 2) {
      return 'Category name must be at least 2 characters';
    }

    if (value.trim().length > 30) {
      return 'Category name must be less than 30 characters';
    }

    return null;
  }

  // Private helper method for Luhn algorithm
  static bool _isValidLuhn(String cardNumber) {
    int sum = 0;
    bool alternate = false;

    for (int i = cardNumber.length - 1; i >= 0; i--) {
      int digit = int.parse(cardNumber[i]);

      if (alternate) {
        digit *= 2;
        if (digit > 9) {
          digit = digit ~/ 10 + digit % 10;
        }
      }

      sum += digit;
      alternate = !alternate;
    }

    return sum % 10 == 0;
  }
}

// Input formatters for better UX
class CardNumberInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    String text = newValue.text;

    // Remove all non-digits
    text = text.replaceAll(RegExp(r'\D'), '');

    // Limit to 19 digits (longest card number)
    if (text.length > 19) {
      text = text.substring(0, 19);
    }

    // Add spaces every 4 digits
    String formatted = '';
    for (int i = 0; i < text.length; i++) {
      if (i > 0 && i % 4 == 0) {
        formatted += ' ';
      }
      formatted += text[i];
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class ExpiryDateInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    String text = newValue.text.replaceAll(RegExp(r'\D'), '');

    // Limit to 4 digits
    if (text.length > 4) {
      text = text.substring(0, 4);
    }

    // Add slash after 2 digits
    if (text.length >= 3) {
      text = '${text.substring(0, 2)}/${text.substring(2)}';
    }

    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

class CurrencyInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    String text = newValue.text;

    // Remove all non-digits and periods
    text = text.replaceAll(RegExp(r'[^\d\.]'), '');

    // Ensure only one decimal point
    List<String> parts = text.split('.');
    if (parts.length > 2) {
      text = '${parts[0]}.${parts.sublist(1).join('')}';
    }

    // Limit decimal places to 2
    if (parts.length == 2 && parts[1].length > 2) {
      text = '${parts[0]}.${parts[1].substring(0, 2)}';
    }

    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}