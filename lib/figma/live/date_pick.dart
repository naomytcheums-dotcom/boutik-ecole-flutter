import 'package:flutter/material.dart';

/// « AAAA-MM-JJ », ou « JJ/MM/AAAA » quand [slash] est vrai.
String dateText(DateTime d, {bool slash = false}) {
  final j = d.day.toString().padLeft(2, '0'), m = d.month.toString().padLeft(2, '0');
  return slash ? '$j/$m/${d.year}' : '${d.year}-$m-$j';
}

/// Date déjà saisie dans l'un des deux formats, ou null.
DateTime? parseDateText(String s) {
  final t = s.trim();
  final m = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$').firstMatch(t);
  if (m != null) return DateTime(int.parse(m[3]!), int.parse(m[2]!), int.parse(m[1]!));
  return t.length < 10 ? null : DateTime.tryParse(t.substring(0, 10));
}

/// Ouvre le calendrier et écrit la date choisie dans [c].
Future<bool> pickDateInto(BuildContext context, TextEditingController c, {bool slash = false}) async {
  final first = DateTime(1940), last = DateTime(2100);
  var initial = parseDateText(c.text) ?? DateTime.now();
  if (initial.isBefore(first) || initial.isAfter(last)) initial = DateTime.now();
  final d = await showDatePicker(context: context, initialDate: initial, firstDate: first, lastDate: last);
  if (d == null) return false;
  c.text = dateText(d, slash: slash);
  return true;
}
