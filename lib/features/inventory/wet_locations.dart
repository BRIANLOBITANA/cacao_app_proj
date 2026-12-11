String? fermentationBoxNumber(String? raw) {
  if (raw == null) return null;
  final value = raw.trim().toLowerCase();
  if (value == '1' || value == 'box 1' || value == 'fermentation box 1') {
    return '1';
  }
  if (value == '2' || value == 'box 2' || value == 'fermentation box 2') {
    return '2';
  }
  return null;
}

String fermentationBoxLabel(String? raw) {
  final known = fermentationBoxNumber(raw);
  if (known != null) return 'Fermentation Box $known';
  final legacy = RegExp(
    r'^(?:fermentation )?box\s*(\d+)$|^EX-box(\d+)$',
    caseSensitive: false,
  ).firstMatch(raw?.trim() ?? '');
  final number = legacy?.group(1) ?? legacy?.group(2);
  return number == null ? 'Fermentation box' : 'Fermentation Box $number';
}
