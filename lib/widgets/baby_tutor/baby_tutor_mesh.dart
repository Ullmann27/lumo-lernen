import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../fox/lumo_animated_fox.dart';
import 'baby_tutor_audio.dart';
import 'baby_tutor_motion.dart';

class BabyTutorMesh {
  BabyTutorMesh._(this.xyz, this.faces, this.materials, this.morphs,
      this.normals, this.uvs, this.texturePath);
  final Float32List xyz, normals;
  final Int32List faces;
  final List<List<int>> materials;
  final Map<String, List<(int, double, double, double)>> morphs;
  int get vertexCount => xyz.length ~/ 3;
  final Float32List uvs;
  final String? texturePath;
  ui.Image? texture;
  ui.ImageShader? shader;

  static Future<BabyTutorMesh>? _cached;
  static Future<BabyTutorMesh> load() => _cached ??= rootBundle
          .loadString('assets/baby_tutor/mesh.json')
          .then((source) => compute(decode, source))
          .then((mesh) async {
        if (mesh.texturePath != null &&
            mesh.uvs.length == mesh.vertexCount * 2) {
          try {
            final bytes = await rootBundle.load(mesh.texturePath!);
            final codec = await ui.instantiateImageCodec(bytes.buffer
                .asUint8List(bytes.offsetInBytes, bytes.lengthInBytes));
            try {
              mesh.texture = (await codec.getNextFrame()).image;
              mesh.shader = ui.ImageShader(mesh.texture!, TileMode.clamp,
                  TileMode.clamp, Matrix4.identity().storage,
                  filterQuality: FilterQuality.medium);
            } finally {
              codec.dispose();
            }
          } on Exception {
            /* The mesh's original per-face colors remain available. */
          }
        }
        return mesh;
      });

  static BabyTutorMesh decode(String source) {
    final json = jsonDecode(source) as Map<String, dynamic>;
    final positions = json['positions'] as List;
    final xyz = Float32List.fromList([
      for (final p in positions)
        for (final n in p) (n as num).toDouble()
    ]);
    final faces = Int32List.fromList([
      for (final tri in json['triangles'])
        for (final n in tri) n as int
    ]);
    final multiplier = json['materialScale'] == 1 ? 255 : 1;
    final colors = [
      for (final rgb in json['materials'])
        [for (final c in rgb) ((c as num) * multiplier).round().clamp(0, 255)]
    ];
    if (xyz.isEmpty ||
        xyz.length % 3 != 0 ||
        faces.length % 4 != 0 ||
        faces.isEmpty) {
      throw const FormatException('Ungültiges Lumo-Modell');
    }
    final morphs = <String, List<(int, double, double, double)>>{
      for (final entry in (json['morphs'] as Map<String, dynamic>).entries)
        entry.key: [
          for (final d in entry.value)
            (
              d[0] as int,
              (d[1] as num).toDouble(),
              (d[2] as num).toDouble(),
              (d[3] as num).toDouble()
            )
        ],
    };
    final normals = Float32List(xyz.length);
    for (var f = 0; f < faces.length; f += 4) {
      final a = faces[f] * 3, b = faces[f + 1] * 3, c = faces[f + 2] * 3;
      final ux = xyz[b] - xyz[a],
          uy = xyz[b + 1] - xyz[a + 1],
          uz = xyz[b + 2] - xyz[a + 2];
      final vx = xyz[c] - xyz[a],
          vy = xyz[c + 1] - xyz[a + 1],
          vz = xyz[c + 2] - xyz[a + 2];
      final nx = uy * vz - uz * vy,
          ny = uz * vx - ux * vz,
          nz = ux * vy - uy * vx;
      for (final j in [a, b, c]) {
        normals[j] += nx;
        normals[j + 1] += ny;
        normals[j + 2] += nz;
      }
    }
    for (var j = 0; j < normals.length; j += 3) {
      final length = math.sqrt(normals[j] * normals[j] +
          normals[j + 1] * normals[j + 1] +
          normals[j + 2] * normals[j + 2]);
      if (length > 0) {
        normals[j] /= length;
        normals[j + 1] /= length;
        normals[j + 2] /= length;
      }
    }
    final uvs = Float32List.fromList([
      for (final uv in json['uvs'] ?? const [])
        for (final v in uv) (v as num).toDouble()
    ]);
    return BabyTutorMesh._(
        xyz, faces, colors, morphs, normals, uvs, json['texture'] as String?);
  }
}

/// One depth-sorted draw call for the Blender triangles. The small and large
/// views use the same geometry, camera and articulated mouth.
class BabyTutorModelView extends StatefulWidget {
  const BabyTutorModelView(
      {super.key,
      required this.height,
      this.line = TutorLine.intro,
      this.mouth = 'rest',
      this.marked = false,
      this.quiet = false,
      this.interactive = true,
      this.motionClip,
      this.beforeMotion = const [],
      this.afterMotion = const [],
      this.targetOnLeft = false,
      this.replay = 0,
      this.fallback,
      this.closeUp = false});
  final String? motionClip;
  final List<String> beforeMotion, afterMotion;
  final bool targetOnLeft;
  final int replay;
  final Widget? fallback;
  final double height;
  final TutorLine line;
  final String mouth;
  final bool marked, quiet, interactive, closeUp;
  @override
  State<BabyTutorModelView> createState() => _BabyTutorModelViewState();
}

class _BabyTutorModelViewState extends State<BabyTutorModelView>
    with TickerProviderStateMixin {
  late final _motion =
      AnimationController(vsync: this, duration: const Duration(seconds: 6));
  late final _blend = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 75), value: 1);
  String _previousMouth = 'rest';
  late final _point = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 240));
  late final _success = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 960), value: 1);
  late final _body = AnimationController(vsync: this);
  BabyTutorMotion? _skeleton;
  bool _requested = false, _unavailable = false;
  (String?, int, bool)? _current;
  String? _playing;
  List<String> _queue = const [];
  int _queueIndex = 0;
  void _advanceBody(AnimationStatus status) {
    if (status != AnimationStatus.completed ||
        _quiet ||
        _queueIndex + 1 >= _queue.length) return;
    if (mounted)
      setState(() {
        _queueIndex++;
        _playBody();
      });
  }

  void _playBody() {
    _playing = _queue[_queueIndex];
    final clip = _skeleton!.clips[_playing]!;
    _body.stop();
    _body.duration = Duration(microseconds: (1000000 * clip.seconds).round());
    if (_quiet) {
      _body.value = .46;
      return;
    }
    _body.value = 0;
    final last = _queueIndex == _queue.length - 1;
    if (last && _playing!.startsWith('tutor_point_')) {
      _body.animateTo(.46,
          duration: _body.duration! * .46, curve: Curves.easeInOut);
    } else if (last && clip.loop) {
      _body.repeat();
    } else {
      _body.forward();
    }
  }

  void _syncBody() {
    final name = widget.motionClip;
    if (name == null) {
      _body.stop();
      _current = null;
      _playing = null;
      _queue = const [];
      return;
    }
    if (!_requested) {
      _requested = true;
      BabyTutorMotion.load().then((data) {
        if (mounted)
          setState(() {
            _skeleton = data;
            _syncBody();
          });
      }, onError: (Object error) {
        if (mounted)
          setState(() {
            _unavailable = true;
          });
      });
    }
    final asset = _skeleton;
    final current = (name, widget.replay, _quiet);
    if (asset == null || current == _current) return;
    _current = current;
    _queue =
        _quiet ? [name] : [...widget.beforeMotion, name, ...widget.afterMotion];
    if (_queue.any((clip) => !asset.clips.containsKey(clip))) {
      _unavailable = true;
      return;
    }
    _queueIndex = 0;
    _playBody();
  }

  final _phase = ValueNotifier<double>(0);
  @override
  void initState() {
    super.initState();
    _body.addStatusListener(_advanceBody);
    _motion.addListener(() {
      _phase.value = (_motion.value * 144).floor() / 144;
    });
  }

  double _yaw = 0;
  bool get _quiet =>
      widget.quiet ||
      MediaQuery.disableAnimationsOf(context) ||
      !TickerMode.of(context);
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(BabyTutorModelView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.beforeMotion, widget.beforeMotion) ||
        !listEquals(oldWidget.afterMotion, widget.afterMotion)) _current = null;
    if (oldWidget.line != TutorLine.right &&
        widget.line == TutorLine.right &&
        !_quiet) {
      _success.forward(from: 0);
    }
    if (oldWidget.mouth != widget.mouth) {
      _previousMouth = oldWidget.mouth;
      if (widget.mouth == 'rest' || _quiet) {
        _blend.value = 1;
      } else {
        _blend.forward(from: 0);
      }
    }
    _sync();
  }

  void _sync() {
    _syncBody();
    final target = widget.marked &&
            (widget.line == TutorLine.bridge ||
                widget.line == TutorLine.rest ||
                widget.line == TutorLine.wrong)
        ? 1.0
        : 0.0;
    if (_quiet) {
      _point.value = target;
    } else if (_point.value != target) {
      _point.animateTo(target, curve: Curves.easeOutCubic);
    }
    if (_quiet || (!widget.interactive && widget.motionClip == null)) {
      _motion.stop();
      _motion.value = 0;
    } else if (!_motion.isAnimating) {
      _motion.repeat();
    }
  }

  @override
  void dispose() {
    _body.dispose();
    _success.dispose();
    _point.dispose();
    _motion.dispose();
    _phase.dispose();
    _blend.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        height: widget.height,
        child: Semantics(
          image: true,
          label: 'Dreidimensionaler Baby-Lumo',
          hint: widget.interactive ? 'Zum Drehen waagrecht wischen.' : null,
          child: GestureDetector(
            key: const ValueKey('baby-tutor-model'),
            onHorizontalDragUpdate: widget.interactive
                ? (d) => setState(
                    () => _yaw = (_yaw + d.delta.dx * .012) % (math.pi * 2))
                : null,
            child: FutureBuilder<BabyTutorMesh>(
                future: BabyTutorMesh.load(),
                builder: (context, snapshot) {
                  if (snapshot.hasError ||
                      _unavailable ||
                      !snapshot.hasData ||
                      (widget.motionClip != null && _skeleton == null)) {
                    return widget.fallback ??
                        Center(
                            child: LumoAnimatedFox(
                                moving: false,
                                size: widget.height * .82,
                                reducedMotion: _quiet,
                                mouthOverride: 0,
                                conversationPerformance: true));
                  }
                  return RepaintBoundary(
                      child: CustomPaint(
                          painter: BabyTutorMeshPainter(
                              snapshot.requireData,
                              _phase,
                              _yaw,
                              widget.line,
                              _quiet ? 'rest' : widget.mouth,
                              widget.marked,
                              _quiet,
                              _blend,
                              _previousMouth,
                              widget.closeUp,
                              _point,
                              celebration: _success,
                              skeleton: _skeleton,
                              motionClip: _playing,
                              targetOnLeft: widget.targetOnLeft,
                              body: _body),
                          child: const SizedBox.expand()));
                }),
          ),
        ),
      );
}

class BabyTutorMeshPainter extends CustomPainter {
  BabyTutorMeshPainter(
      this.mesh,
      this.clock,
      this.yaw,
      this.line,
      this.mouth,
      this.marked,
      this.quiet,
      this.blend,
      this.previousMouth,
      this.closeUp,
      this.point,
      {this.targetOnLeft = false,
      this.skeleton,
      this.motionClip,
      this.body = const AlwaysStoppedAnimation(0),
      this.celebration = const AlwaysStoppedAnimation(1)})
      : super(
            repaint:
                Listenable.merge([clock, blend, point, celebration, body]));
  final bool targetOnLeft;
  final BabyTutorMotion? skeleton;
  final String? motionClip;
  final Animation<double> body;
  final BabyTutorMesh mesh;
  final ValueListenable<double> clock;
  final Animation<double> blend, point, celebration;
  final String previousMouth;
  final bool closeUp;
  final double yaw;
  final TutorLine line;
  final String mouth;
  final bool marked, quiet;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final n = mesh.vertexCount,
        xyz = Float32List.fromList(mesh.xyz),
        normals = mesh.normals;
    final sx = Float32List(n),
        sy = Float32List(n),
        sz = Float32List(n),
        light = Float32List(n);
    void morph(String name, double weight) {
      if (weight <= 0) return;
      for (final d
          in mesh.morphs[name] ?? const <(int, double, double, double)>[]) {
        final vertex = d.$1 * 3;
        xyz[vertex] += d.$2 * weight;
        xyz[vertex + 1] += d.$3 * weight;
        xyz[vertex + 2] += d.$4 * weight;
      }
    }

    final phase = clock.value;
    final pointing = point.value;
    // The ten-frame is on screen right. Select the corresponding paw on
    // both front and rear camera views; free rotation never changes the task.
    final c = math.cos(yaw), s = math.sin(yaw);
    if (pointing > 0) {
      final arm = c >= 0 ? 'pointRight' : 'pointLeft';
      final stops = ['', '${arm}25', '${arm}50', '${arm}75', arm];
      if (motionClip == null && mesh.morphs.containsKey(stops[1])) {
        final t = pointing * 4;
        final lower = t.floor(), upper = t.ceil();
        if (lower > 0) morph(stops[lower], 1 - (t - lower));
        if (upper != lower) morph(stops[upper], t - lower);
      } else if (motionClip == null) {
        morph(arm, pointing);
      }
      final right = (c >= 0) != targetOnLeft;
      morph(right ? 'gazeRight' : 'gazeLeft', .92 * pointing);
      morph(right ? 'turnRight' : 'turnLeft', .65 * pointing);
    }
    if (line == TutorLine.right) {
      morph('smile', .84);
      if (!quiet) {
        final nod = math.sin(celebration.value * math.pi);
        morph('nod', nod * .80);
        morph('tailSwayRight', nod * .32);
      }
    }
    if (!quiet) {
      final breathing = (1 - math.cos(phase * math.pi * 2)) * .5;
      final sway = math.sin(phase * math.pi * 2);
      morph('breathe', breathing * .65);
      morph('weightShift', breathing * .32);
      morph(sway >= 0 ? 'tailSwayRight' : 'tailSwayLeft', sway.abs() * .48);
      morph('blink', math.max(0, 1 - (phase - .67).abs() / .03));
      if (pointing == 0 && line != TutorLine.right) {
        morph('nod', .10 + .08 * math.sin(phase * math.pi * 2));
      }
      if (mouth != 'rest') {
        morph(previousMouth, 1 - blend.value);
        morph(mouth, blend.value);
      }
    }
    if (motionClip != null) skeleton?.deform(xyz, motionClip!, body.value);
    const frontLight = .68;
    final scale =
        math.min(size.width * .62, size.height * (closeUp ? .43 : .42));
    final originX = size.width * .40 -
        (motionClip == 'tutor_walk_in_place'
            ? size.width * .28 * (1 - body.value)
            : 0);
    for (var i = 0; i < n; i++) {
      final j = i * 3;
      final x = xyz[j], y = xyz[j + 1], z = xyz[j + 2];
      final xView = c * x + s * z, zView = -s * x + c * z;
      final perspective = 3.9 / (3.9 - zView);
      sx[i] = originX + xView * scale * perspective;
      sy[i] = size.height * .51 - (y - 1) * scale * perspective;
      sz[i] = zView;
      final nx = c * normals[j] + s * normals[j + 2],
          nz = -s * normals[j] + c * normals[j + 2];
      final diffuse =
          math.max(0.0, -.38 * nx + .61 * normals[j + 1] + frontLight * nz);
      light[i] = .69 + .38 * diffuse;
    }
    final ground = Offset(originX, sy.reduce(math.max));
    canvas.drawOval(
        Rect.fromCenter(
            center: ground, width: scale * .72, height: scale * .065),
        Paint()..color = const Color(0x44302025));
    final faces = mesh.faces;
    final indices = <int>[];
    final depth = Float32List(faces.length ~/ 4);
    for (var t = 0; t < faces.length; t += 4) {
      final a = faces[t], b = faces[t + 1], d = faces[t + 2];
      if ((sx[b] - sx[a]) * (sy[d] - sy[a]) -
              (sy[b] - sy[a]) * (sx[d] - sx[a]) >=
          0) {
        continue;
      }
      indices.add(t);
      depth[t ~/ 4] = sz[a] + sz[b] + sz[d];
    }
    indices.sort((a, b) => depth[a ~/ 4].compareTo(depth[b ~/ 4]));
    final points = Float32List(indices.length * 6),
        colors = Int32List(indices.length * 3);
    final image = mesh.texture;
    final texcoords = image == null ? null : Float32List(points.length);
    var out = 0;
    for (final t in indices) {
      final rgb = mesh.materials[faces[t + 3]];
      for (var k = 0; k < 3; k++) {
        final i = faces[t + k], l = light[i];
        points[out * 2] = sx[i];
        points[out * 2 + 1] = sy[i];
        if (texcoords != null && image != null) {
          texcoords[out * 2] = mesh.uvs[i * 2] * image.width;
          texcoords[out * 2 + 1] = mesh.uvs[i * 2 + 1] * image.height;
          final shade = (255 * l).round().clamp(0, 255);
          colors[out] = 0xff000000 | shade << 16 | shade << 8 | shade;
        } else {
          colors[out] = 0xff000000 |
              ((rgb[0] * l).round().clamp(0, 255) << 16) |
              ((rgb[1] * l).round().clamp(0, 255) << 8) |
              (rgb[2] * l).round().clamp(0, 255);
        }
        out++;
      }
    }
    final vertices = ui.Vertices.raw(ui.VertexMode.triangles, points,
        colors: colors, textureCoordinates: texcoords);
    canvas.drawVertices(
        vertices,
        BlendMode.modulate,
        Paint()
          ..color = Colors.white
          ..shader = mesh.shader);
    vertices.dispose();
  }

  @override
  bool shouldRepaint(BabyTutorMeshPainter old) =>
      old.targetOnLeft != targetOnLeft ||
      old.motionClip != motionClip ||
      old.skeleton != skeleton ||
      old.mesh != mesh ||
      old.yaw != yaw ||
      old.line != line ||
      old.mouth != mouth ||
      old.marked != marked ||
      old.quiet != quiet ||
      old.closeUp != closeUp ||
      old.previousMouth != previousMouth;
}
