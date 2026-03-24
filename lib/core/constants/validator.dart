class MyValidators {
  static String? displayNamevalidator(String? displayName) {
    if (displayName == null || displayName.isEmpty) {
      return 'Display name cannot be empty';
    }
    if (displayName.length < 3 || displayName.length > 20) {
      return 'Display name must be between 3 and 20 characters';
    }

    return null; // Return null if display name is valid
  }

  static String? emailValidator(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter an email';
    }
    if (!RegExp(r'\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Z|a-z]{2,}\b')
        .hasMatch(value)) {
      return 'Please enter a valid email';
    }
    return null;
  }

  static String? passwordValidator(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter a password';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters long';
    }
    return null;
  }

  static String? repeatPasswordValidator({String? value, String? password}) {
    if (value != password) {
      return 'Passwords do not match';
    }
    return null;
  }

  static String? uploadProdTexts({String? value, String? toBeReturnedString}) {
    if (value == null || value.isEmpty) {
      return toBeReturnedString;
    }
    return null;
  }

  // Additional validators that might be useful for your login system
  static String? phoneValidator(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter a phone number';
    }
    // Basic phone number validation (adjust based on your requirements)
    if (!RegExp(r'^[+]*[(]{0,1}[0-9]{1,4}[)]{0,1}[-\s\./0-9]*$').hasMatch(value)) {
      return 'Please enter a valid phone number';
    }
    return null;
  }

  static String? addressValidator(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter an address';
    }
    if (value.length < 5) {
      return 'Address must be at least 5 characters long';
    }
    return null;
  }

  static String? cityValidator(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter a city';
    }
    if (value.length < 2) {
      return 'City name must be at least 2 characters long';
    }
    return null;
  }

  static String? zipCodeValidator(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter a zip code';
    }
    // Basic zip code validation (adjust based on your country)
    if (!RegExp(r'^[0-9]{5}(?:-[0-9]{4})?$').hasMatch(value)) {
      return 'Please enter a valid zip code';
    }
    return null;
  }

  static String? countryValidator(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please select a country';
    }
    return null;
  }

  // Credit card validators (if needed for your ecommerce app)
  static String? cardNumberValidator(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter a card number';
    }
    // Simple card number validation (Luhn algorithm would be better)
    if (!RegExp(r'^[0-9]{13,19}$').hasMatch(value.replaceAll(' ', ''))) {
      return 'Please enter a valid card number';
    }
    return null;
  }

  static String? expiryDateValidator(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter an expiry date';
    }
    if (!RegExp(r'^(0[1-9]|1[0-2])\/?([0-9]{2})$').hasMatch(value)) {
      return 'Please enter a valid expiry date (MM/YY)';
    }
    return null;
  }

  static String? cvvValidator(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter a CVV';
    }
    if (!RegExp(r'^[0-9]{3,4}$').hasMatch(value)) {
      return 'Please enter a valid CVV';
    }
    return null;
  }

  // Quantity validator for products
  static String? quantityValidator(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter a quantity';
    }
    final quantity = int.tryParse(value);
    if (quantity == null || quantity <= 0) {
      return 'Please enter a valid quantity';
    }
    return null;
  }

  // Price validator
  static String? priceValidator(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter a price';
    }
    final price = double.tryParse(value);
    if (price == null || price <= 0) {
      return 'Please enter a valid price';
    }
    return null;
  }
}