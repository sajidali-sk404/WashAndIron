import 'package:core/core.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

class _Drawing {
  const _Drawing(this.back, this.fill, this.stroke, this.shape, this.lines);
  final Color back;
  final Color fill;
  final Color stroke;
  final String shape;
  final String lines;
}

const _thobe = _Drawing(
  Color(0xFF8FA6F5),
  Color(0xFFFFFFFF),
  Color(0xFFB9C0D8),
  'M40 14 Q50 19 60 14 L72 20 L89 53 L78 58 L69 42 L73 91 Q50 95 27 91 L31 42 L22 58 L11 53 L28 20 Z',
  'M50 17 L50 46 M41 14 L50 23 L59 14',
);
const _drawings = {
  'thobe': _thobe,
  'shemagh': _Drawing(
    Color(0xFFE8E6FB),
    Color(0xFFFFFFFF),
    Color(0xFFC2302A),
    'M18 24 Q50 29 82 24 L84 72 L50 91 L16 72 Z',
    'M18 38 H82 M17 50 H83 M17 62 H83 M30 26 V79 M43 27 V87 M57 27 V87 M70 26 V79',
  ),
  'ghutra': _Drawing(
    Color(0xFFE1F5F0),
    Color(0xFFFFFFFF),
    Color(0xFFC9D2E6),
    'M18 24 Q50 29 82 24 L84 72 L50 91 L16 72 Z',
    'M18 24 L50 60 L82 24 M50 60 V90',
  ),
  'bisht': _Drawing(
    Color(0xFFF1E6CF),
    Color(0xFF3A2A1E),
    Color(0xFFD0A646),
    'M40 12 Q50 17 60 12 L79 20 L91 87 Q50 94 9 87 L21 20 Z',
    'M43 13 L46 90 M57 13 L54 90 M40 12 Q50 22 60 12',
  ),
  'shirt': _Drawing(
    Color(0xFFDDF5A4),
    Color(0xFF4F8FD9),
    Color(0xFF2A5F9E),
    'M38 22 Q50 28 62 22 L74 27 L91 49 L79 58 L70 49 L70 84 Q50 87 30 84 L30 49 L21 58 L9 49 L26 27 Z',
    'M50 26 L50 85 M39 22 L50 33 L61 22',
  ),
  'suit': _Drawing(
    Color(0xFFE8E6FB),
    Color(0xFF33415F),
    Color(0xFFA9B5CF),
    'M37 14 L63 14 L76 20 L88 56 L77 61 L69 44 L70 90 Q50 93 30 90 L31 44 L23 61 L12 56 L24 20 Z',
    'M37 14 L50 50 L63 14 M50 50 V91 M38 66 H44 M56 66 H62',
  ),
  'abaya': _Drawing(
    Color(0xFFE1F5F0),
    Color(0xFF20202A),
    Color(0xFF5A5A6B),
    'M42 12 Q50 17 58 12 L70 19 L93 62 L80 69 L71 50 L81 91 Q50 96 19 91 L29 50 L20 69 L7 62 L30 19 Z',
    'M50 15 L50 93 M42 12 L50 30 L58 12',
  ),
  'blanket': _Drawing(
    Color(0xFFC9D8FF),
    Color(0xFF2F54EB),
    Color(0xFFC8F169),
    'M14 30 Q50 22 86 30 L88 44 L86 58 L88 78 Q50 86 12 78 L14 58 L12 44 Z',
    'M13 44 Q50 37 87 44 M14 58 Q50 52 86 58 M20 72 Q50 78 80 72',
  ),
};

/// Reads the small part of SVG path syntax the drawings use: M L Q H V Z.
Path _path(String source) {
  final path = Path();
  var x = 0.0, y = 0.0;
  for (final m in RegExp('([MLQHVZ])([^MLQHVZ]*)').allMatches(source)) {
    final n = [
      for (final v in RegExp(r'-?[\d.]+').allMatches(m[2]!))
        double.parse(v[0]!),
    ];
    switch (m[1]) {
      case 'M':
        path.moveTo(x = n[0], y = n[1]);
      case 'L':
        path.lineTo(x = n[0], y = n[1]);
      case 'H':
        path.lineTo(x = n[0], y);
      case 'V':
        path.lineTo(x, y = n[0]);
      case 'Q':
        path.quadraticBezierTo(n[0], n[1], x = n[2], y = n[3]);
      case 'Z':
        path.close();
    }
  }
  return path;
}

class _GarmentPainter extends CustomPainter {
  const _GarmentPainter(this.drawing);
  final _Drawing drawing;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100, size.height / 100);
    canvas.drawPath(_path(drawing.shape), Paint()..color = drawing.fill);
    canvas.drawPath(
      _path(drawing.lines),
      Paint()
        ..color = drawing.stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_GarmentPainter old) => old.drawing != drawing;
}

/// The owner's catalogue image, or the built-in drawing.
class GarmentTile extends StatelessWidget {
  const GarmentTile({required this.item, this.size = 64, super.key});
  final ItemType? item;
  final double size;

  @override
  Widget build(BuildContext context) {
    final drawing = _drawings[item?.name.en.trim().toLowerCase()] ?? _thobe;
    final picture = Padding(
      padding: EdgeInsets.all(size * 0.08),
      child: CustomPaint(
        size: Size.square(size * 0.84),
        painter: _GarmentPainter(drawing),
      ),
    );
    final url = item?.imageUrl;
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.24),
        child: ColoredBox(
          color: drawing.back,
          child: SizedBox.square(
            dimension: size,
            child: url == null
                ? picture
                : Image.network(
                    url,
                    fit: BoxFit.cover,
                    cacheWidth: (size * 3).round(),
                    errorBuilder: (_, _, _) => picture,
                  ),
          ),
        ),
      ),
    );
  }
}

String conditionName(AppLocalizations l, ItemCondition c) => switch (c) {
  ItemCondition.stain => l.condStain,
  ItemCondition.tear => l.condTear,
  ItemCondition.missingButton => l.condMissingButton,
  ItemCondition.faded => l.condFaded,
  ItemCondition.worn => l.condWorn,
};

/// "Stain, Tear · note", or "Good condition".
String conditionLine(
  AppLocalizations l,
  List<ItemCondition> conditions,
  String? note,
) => [
  conditions.isEmpty
      ? l.condGood
      : conditions
            .map((c) => conditionName(l, c))
            .join(l.localeName == 'ar' ? '، ' : ', '),
  if (note?.isNotEmpty ?? false) note!,
].join(' · ');
