import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../fox/lumo_animated_fox.dart';
import 'baby_tutor_audio.dart';
import 'baby_tutor_face_performance.dart';
import 'board_rig.dart';
import 'baby_tutor_motion.dart';
import 'baby_tutor_stage.dart';
import 'lumo_board_pointing.dart';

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
  BoardRig? rig;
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
        try {
          final skin=await BabyTutorMotion.load('motion');
          if(skin.vertices==mesh.vertexCount&&skin.joints==27){
            mesh.rig=BoardRig(skin,mesh.xyz,mesh.faces);
          }
        } on Exception {
          // The authored poses remain available without the optional skin.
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
    // Rest sculpt in the authored fox's model space. Feather the change
    // into the muzzle so the UV seam and all speech shapes stay continuous.
    double falloff(double value) {
      final t = value.clamp(0.0, 1.0);
      return t * t * (3 - 2 * t);
    }

    for (var j = 0; j < xyz.length; j += 3) {
      final x = xyz[j], y = xyz[j + 1], z = xyz[j + 2];
      final tip = falloff((z - .52) / .064) *
          falloff((.155 - (x + .005).abs()) / .066) *
          falloff((.123 - (y - 1.328).abs()) / .055);
      xyz[j] -= (x + .005) * .22 * tip;
      xyz[j + 1] -= (y - 1.352) * .39 * tip;
      xyz[j + 2] -= .034 * tip;
    }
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
      this.act,
      this.replay = 0,
      this.fallback,
      this.aim,
      this.chalkContact = 0,
      this.chalkTurn = 0,
      this.chalkPin,
      this.chalkApplause = false,
      this.closeUp = false})
      : assert(motionClip == null || act == null);

  /// One of the first lesson gestures, chosen by the caller.
  final String? motionClip;

  /// Lumo at the board: the view chooses the Meshy movements itself.
  final TutorAct? act;
  final int replay;
  final Widget? fallback;
  final LumoBoardAim? aim;
  final double chalkContact, chalkTurn;
  final Offset? chalkPin;
  final bool chalkApplause;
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
      vsync: this, duration: const Duration(milliseconds: 110), value: 1);
  String _previousMouth = 'rest';
  Map<String, double> _mouthFrom = const {};
  late final _point = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 240));
  late final _success = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 960), value: 1);
  late final _body = AnimationController(vsync: this);
  late final _boardWatchBlend = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 320), value: 1);
  Offset _boardWatchFrom = Offset.zero, _boardWatchTo = Offset.zero;

  void _syncBoardWatch() {
    final aim = widget.aim;
    final act = widget.act;
    var target = Offset.zero;
    if (!_quiet && act != null && act.watchingBoard && !act.pointing &&
        !act.speaking && act.mood == TutorMood.neutral && aim != null) {
      final direction = aim.target - aim.origin;
      final distance = direction.distance;
      if (direction.isFinite && distance >= 12) {
        target = Offset(direction.dx / distance,
            math.max(0.0, direction.dy / distance));
      }
    }
    if (_quiet) {
      _boardWatchBlend.stop();
      _boardWatchFrom = _boardWatchTo = Offset.zero;
      _boardWatchBlend.value = 1;
    } else if (target != _boardWatchTo) {
      // A reflow or target change follows from the current expression, not
      // from the previously requested endpoint.
      _boardWatchFrom = Offset.lerp(_boardWatchFrom, _boardWatchTo,
          tutorEase(_boardWatchBlend.value))!;
      _boardWatchTo = target;
      _boardWatchBlend.forward(from: 0);
    }
  }
  BabyTutorMotion? _skeleton;
  bool _requested = false, _unavailable = false;
  (String?, int, bool)? _current;
  void _syncBody() {
    final name = widget.motionClip;
    if (name == null) {
      _body.stop();
      _current = null;
      return;
    }
    if (!_requested) {
      _requested = true;
      BabyTutorMotion.load().then((data) {
        if (!mounted) return;
        setState(() {
          _skeleton = data;
          _syncBody();
        });
      }, onError: (Object error) {
        if (mounted) setState(() => _unavailable = true);
      });
    }
    final clip = _skeleton?.clips[name];
    final current = (name, widget.replay, _quiet);
    if (clip == null || current == _current) return;
    _current = current;
    _body.stop();
    _body.duration = Duration(microseconds: (1000000 * clip.seconds).round());
    if (_quiet) {
      _body.value = .5;
    } else {
      _body.value = 0;
      if (name.startsWith('tutor_point_')) {
        _body.animateTo(.46,
            duration: _body.duration! * .46, curve: Curves.easeInOut);
      } else if (clip.loop) {
        _body.repeat();
      } else {
        _body.forward();
      }
    }
  }

  // Lumo at the board. `_enter` runs from the edge of the stage (0) to his
  // place (1); `_cross` hands one movement over to the next.
  late final _enter = AnimationController(vsync: this, value: 1);
  late final _cross = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 290), value: 1);
  String? _clip, _fromClip;
  Float32List? _fromPose;
  double _fromPhase = 0, _walkShare = 1;
  double? _fromReach;
  int _turn = 0;
  Object? _scene;
  bool _entered = false, _greeting = false;

  bool get _gestureRunning {
    final clip = _skeleton?.clips[_clip];
    return clip != null && !clip.loop && _body.isAnimating;
  }

  void _play(String name) {
    final clip = _skeleton?.clips[name];
    if (clip == null) return;
    // Keep an identical active gesture moving instead of jumping to frame
    // zero merely because a new lesson beat arrived.
    if (_clip == name && _body.isAnimating) return;
    if (_clip case final current?) {
      final blend = tutorEase(_cross.value);
      final currentReach = BabyTutorMeshPainter.boardReach(current, _body.value);
      final previousReach = _fromReach ??
          BabyTutorMeshPainter.boardReach(_fromClip, _fromPhase);
      _fromReach = currentReach * blend + previousReach * (1 - blend);
      _fromPose = _skeleton!.capturePose(current, _body.value,
          bindPose: BabyTutorMeshPainter.isBoardGesture(current),
          from: _fromClip, fromPhase: _fromPhase, mix: blend,
          fromBindPose: BabyTutorMeshPainter.isBoardGesture(_fromClip),
          fromPose: _fromPose);
      _fromClip = current;
      _fromPhase = _body.value;
      _cross.forward(from: 0);
    }
    _clip = name;
    _body.stop();
    _body.duration = Duration(microseconds: (1000000 * clip.seconds).round());
    _body.value = 0;
    if (clip.loop) {
      _body.repeat();
    } else {
      _body.forward();
    }
  }

  void _syncAct({bool ended = false}) {
    final act = widget.act!;
    if (!_requested) {
      _requested = true;
      BabyTutorMotion.load(TutorAct.set).then((data) {
        if (!mounted) return;
        setState(() {
          _skeleton = data;
          _syncAct();
        });
      }, onError: (Object error) {
        if (mounted) setState(() => _unavailable = true);
      });
    }
    if (_quiet) {
      final (clip, phase) = act.still;
      _entered = true;
      _greeting = false;
      _scene = null;
      _body.stop();
      _clip = clip;
      _fromClip = null;
      _fromPose = null;
      _fromReach = null;
      _body.value = phase;
      _cross.value = 1;
      _enter.value = 1;
      return;
    }
    // He waits beside the stage until his movements are loaded.
    if (!_entered && act.entrance) _enter.value = 0;
    if (_skeleton == null) return;
    if (!_entered) {
      _entered = true;
      if (act.entrance) {
        _beginEntrance();
        return;
      }
    }
    if (_enter.value < 1 || _greeting) return;
    if (act.scene != _scene) {
      _scene = act.scene;
      _turn = 0;
      final next = act.clip(0);
      // A gesture under way ends by itself before Lumo stands still again.
      if (next != TutorAct.idle || !_gestureRunning ||
          act.watchingBoard && !act.speaking) {
        _play(next);
      }
      return;
    }
    final next = act.clip(_turn);
    if (ended || (!_gestureRunning && next != _clip)) _play(next);
  }

  void _beginEntrance() {
    _play(TutorAct.walk);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _enter.value != 0 || _enter.isAnimating) return;
      final size = context.size;
      if (size == null || size.isEmpty) {
        setState(() {
          _enter.value = 1;
          _syncAct();
        });
        return;
      }
      final walk = BabyTutorMeshPainter.entranceDistance(size, widget.closeUp) /
          TutorAct.walkSpeed;
      const turn = .45;
      setState(() => _walkShare = walk / (walk + turn));
      _enter.duration = Duration(milliseconds: ((walk + turn) * 1000).round());
      _enter.forward(from: 0);
    });
  }

  /// Arrived: Lumo turns to the child and waves.
  void _entranceStep() {
    if (!_enter.isAnimating ||
        _greeting ||
        _clip != TutorAct.walk ||
        _enter.value < _walkShare) {
      return;
    }
    setState(() {
      _greeting = true;
      _play(TutorAct.wave);
    });
  }

  void _gestureEnded(AnimationStatus status) {
    if (status != AnimationStatus.completed ||
        widget.act == null ||
        !mounted ||
        _quiet) {
      return;
    }
    setState(() {
      if (_greeting) {
        _greeting = false;
        _scene = null;
        _syncAct();
      } else {
        _turn++;
        _syncAct(ended: true);
      }
    });
  }

  final _phase = ValueNotifier<double>(0);
  final _faceSeconds = ValueNotifier<double>(0);
  double _lastMotionValue = 0;
  int _faceCycles = 0;
  @override
  void initState() {
    super.initState();
    _body.addStatusListener(_gestureEnded);
    _enter.addListener(_entranceStep);
    _motion.addListener(() {
      final now = _motion.value;
      if (now < _lastMotionValue && _motion.isAnimating) {
        _faceCycles = (_faceCycles + 1) % 4;
      }
      _lastMotionValue = now;
      // Preserve the established 24 Hz model paint cadence. The independent
      // four-cycle time stamp makes eyelid motion vary across breath cycles.
      final step = (now * 144).floor() / 144;
      _phase.value = step;
      _faceSeconds.value = 6 * (_faceCycles + step);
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
    if (oldWidget.line != TutorLine.right &&
        widget.line == TutorLine.right &&
        !_quiet) {
      _success.forward(from: 0);
    }
    if (oldWidget.mouth != widget.mouth) {
      // The mouth glides on from wherever it is right now, also when it
      // closes. It never jumps shut between two sounds.
      final done = tutorEase(_blend.value);
      final from = <String, double>{};
      _mouthFrom.forEach((shape, weight) {
        if (weight * (1 - done) > .02) from[shape] = weight * (1 - done);
      });
      if (oldWidget.mouth != 'rest') {
        from[oldWidget.mouth] = (from[oldWidget.mouth] ?? 0) + done;
      }
      _mouthFrom = from;
      _previousMouth = oldWidget.mouth;
      if (_quiet) {
        _blend.value = 1;
      } else {
        // Close gently between sentences, but reach short consonants in time.
        _blend.duration=Duration(milliseconds:widget.mouth=='rest'?110:widget.mouth=='M'?48:72);
        _blend.forward(from: 0);
      }
    }
    _sync();
  }

  void _sync() {
    _syncBoardWatch();
    if (widget.act != null) {
      _syncAct();
    } else {
      _syncBody();
    }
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
    if (_quiet ||
        (!widget.interactive &&
            widget.motionClip == null &&
            widget.act == null)) {
      _motion.stop();
      _motion.value = 0;
    } else if (!_motion.isAnimating) {
      _motion.repeat();
    }
  }

  @override
  void dispose() {
    _enter.dispose();
    _cross.dispose();
    _body.dispose();
    _boardWatchBlend.dispose();
    _success.dispose();
    _point.dispose();
    _motion.dispose();
    _phase.dispose();
    _faceSeconds.dispose();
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
                  final figure = RepaintBoundary(
                      child: CustomPaint(
                          painter: BabyTutorMeshPainter(
                              snapshot.requireData,
                              _phase,
                              _yaw + widget.chalkTurn,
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
                              motionClip: widget.act == null
                                  ? widget.motionClip
                                  : _clip,
                              body: _body,
                              mouthFrom: _mouthFrom,
                              faceSeconds: _faceSeconds,
                              boardWatchFrom: _boardWatchFrom,
                              boardWatchTo: _boardWatchTo,
                              boardWatchBlend: _boardWatchBlend,
                              fromClip: _fromClip,
                              fromPose: _fromPose,
                              fromReach: _fromReach,
                              fromPhase: _fromPhase,
                              cross: _cross,
                              entrance: _enter,
                              aim: widget.aim,
                              chalkContact: widget.chalkContact,
                              chalkPin: widget.chalkPin,
                              chalkApplause: widget.chalkApplause,
                              walkShare: _walkShare),
                          child: const SizedBox.expand()));
                  if (widget.act == null) return figure;
                  // Lumo comes in from the edge of his own stage and never
                  // walks across the neighbouring task.
                  return AnimatedBuilder(
                      animation: _enter,
                      child: figure,
                      builder: (context, child) => ClipRect(
                          clipBehavior:
                              _enter.value < 1 ? Clip.hardEdge : Clip.none,
                          child: child));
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
      {this.skeleton,
      this.motionClip,
      this.body = const AlwaysStoppedAnimation(0),
      this.celebration = const AlwaysStoppedAnimation(1),
      this.mouthFrom,
      this.faceSeconds,
      this.boardWatchFrom = Offset.zero,
      this.boardWatchTo = Offset.zero,
      this.boardWatchBlend = const AlwaysStoppedAnimation(1),
      this.fromClip,
      this.fromPose,
      this.fromReach,
      this.fromPhase = 0,
      this.cross = const AlwaysStoppedAnimation(1),
      this.entrance = const AlwaysStoppedAnimation(1),
      this.aim,
      this.chalkContact = 0,
      this.chalkPin,
      this.chalkApplause = false,
      this.walkShare = 1})
      : super(
            repaint: Listenable.merge(
                [clock, if (faceSeconds != null) faceSeconds, blend, point, celebration, body, cross, entrance, boardWatchBlend]));
  final BabyTutorMotion? skeleton;
  final String? motionClip;
  final Animation<double> body;

  /// Mouth shapes that are still fading out, with their weights.
  final Map<String, double>? mouthFrom;
  final ValueListenable<double>? faceSeconds;

  /// The movement that hands over to [motionClip], frozen at [fromPhase].
  final String? fromClip;
  final Float32List? fromPose;
  final double? fromReach;
  final double fromPhase;
  final Animation<double> cross;

  /// 0: Lumo is still beside the stage. Up to [walkShare] he walks to his
  /// place, after that he turns to the child.
  final Animation<double> entrance;
  final double walkShare;
  final LumoBoardAim? aim;
  final double chalkContact;
  final Offset? chalkPin;
  final bool chalkApplause;

  final Offset boardWatchFrom, boardWatchTo;
  final Animation<double> boardWatchBlend;

  ({double horizontal, double down}) get boardWatch {
    if (quiet) return (horizontal: 0, down: 0);
    final look = Offset.lerp(boardWatchFrom, boardWatchTo,
        tutorEase(boardWatchBlend.value))!;
    return (horizontal: look.dx, down: look.dy);
  }

  /// While walking, Lumo looks to the board on screen right.
  static const walkYaw = 1.2;

  static double stageScale(Size size, bool closeUp) =>
      math.min(size.width * .62, size.height * (closeUp ? .43 : .42));

  // Use the progressive bent-elbow poses authored on Baby-Lumo for board
  // gestures. Keep the rig for breathing, walking and transitions.
  static bool isBoardGesture(String? clip) =>
      clip == 'tafel_point' || clip == 'tafel_show';

  static double boardReach(String? clip, double phase) {
    if (!isBoardGesture(clip)) return 0;
    final lift = Curves.easeInOut.transform((phase / .25).clamp(0.0, 1.0));
    final lower = Curves.easeInOut.transform(((1 - phase) / .22).clamp(0.0, 1.0));
    return lift * lower * (clip == 'tafel_show' ? .74 : 1);
  }

  /// From just outside the left edge to Lumo's place, in model units.
  static double entranceDistance(Size size, bool closeUp) =>
      size.width * .40 / stageScale(size, closeUp) + .8;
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
    void morph(String name, double weight, {bool vowel = false}) {
      if (weight <= 0) return;
      for (final d
          in mesh.morphs[name] ?? const <(int, double, double, double)>[]) {
        final vertex = d.$1 * 3;
        final gain = vowel
            ? tutorMouthGain(name, mesh.xyz[vertex], mesh.xyz[vertex + 1],
                mesh.xyz[vertex + 2])
            : 1.0;
        // A/E/O open the mouth vertically, without widening the muzzle or
        // pushing the nose/skin forward.
        xyz[vertex] += d.$2 * weight;
        xyz[vertex + 1] += d.$3 * weight * gain;
        xyz[vertex + 2] += d.$4 * weight;
      }
    }

    final phase = clock.value;
    final crossWeight = tutorEase(cross.value);
    final pointing = chalkContact > 0
        ? .87 * chalkContact
        : motionClip == null
        ? point.value
        : boardReach(motionClip, body.value) * crossWeight +
            (fromReach ?? boardReach(fromClip, fromPhase)) * (1 - crossWeight);
    // Look ahead of the paw and let the head follow. Both measures are
    // continuous through the return gesture and respect the quiet pose.
    final attention = pointing * (2 - pointing);
    final scale = stageScale(size, closeUp);
    var view = yaw, shift = 0.0;
    if (entrance.value < 1) {
      final e = entrance.value;
      final walked = walkShare <= 0 ? 1.0 : (e / walkShare).clamp(0.0, 1.0);
      final turned = walkShare >= 1
          ? 1.0
          : ((e - walkShare) / (1 - walkShare)).clamp(0.0, 1.0);
      shift = -entranceDistance(size, closeUp) * (1 - walked);
      view += walkYaw * (1 - Curves.easeInOut.transform(turned));
    }
    // The ten-frame is on screen right. Select the corresponding paw on
    // both front and rear camera views; free rotation never changes the task.
    if (!quiet && closeUp && entrance.value >= 1) {
      view += .09 * pointing * math.cos(view);
    }
    final c = math.cos(view), s = math.sin(view);
    if (pointing > 0) {
      final right = (c >= 0) == (aim?.pointsRight ?? true);
      final arm = right ? 'pointRight' : 'pointLeft';
      final stops = ['', '${arm}25', '${arm}50', '${arm}75', arm];
      if(mesh.rig!=null){
        mesh.rig!.pose(xyz, pointing, attention, right,
            pitch: aim?.pitch ?? 0,
            protectTorso: chalkPin != null || chalkApplause);
      }else if (mesh.morphs.containsKey(stops[1])) {
        // A quartic Bézier through the authored paw poses keeps velocity
        // continuous at quarter turns. The rest pose contributes no delta.
        final t = pointing, u = 1 - t;
        morph(stops[1], 4 * u * u * u * t);
        morph(stops[2], 6 * u * u * t * t);
        morph(stops[3], 4 * u * t * t * t);
        morph(stops[4], t * t * t * t);
      } else {
        morph(arm, pointing);
      }
      morph(right ? 'gazeRight' : 'gazeLeft', .94 * attention);
      if(mesh.rig==null)morph(right ? 'turnRight' : 'turnLeft', .38 * attention);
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
      morph('blink', tutorBlinkAt(faceSeconds?.value ?? phase * 6));
      if (line != TutorLine.right) {
        final watch = boardWatch;
        final strength = watch.horizontal.abs() * (1 - attention);
        if (strength > 0) {
          final right = (c >= 0) == (watch.horizontal >= 0);
          morph(right ? 'gazeRight' : 'gazeLeft', .50 * strength);
          morph(right ? 'turnRight' : 'turnLeft', .64 * strength);
        }
        // Keep the planted idle pose and use only a bounded share of the
        // existing weighted head morph. There is no approval nod while
        // watching the pencil move below the presenter.
        final idleNod = (.10 + .08 * math.sin(phase * math.pi * 2)) *
            (1 - math.max(watch.down, watch.horizontal.abs()));
        morph('nod', (1 - attention) * (.53 * watch.down + idleNod));
      }
      final arrived = tutorEase(blend.value);
      (mouthFrom ?? {if (previousMouth != 'rest') previousMouth: 1.0})
          .forEach((shape, weight) => morph(shape, weight * (1 - arrived), vowel: true));
      if (mouth != 'rest') morph(mouth, arrived, vowel: true);
    }
    if (motionClip != null) {
      skeleton?.deform(xyz, motionClip!, body.value,
          bindPose: isBoardGesture(motionClip),
          fromBindPose: isBoardGesture(fromClip),
          fromPose: fromPose,
          from: fromClip,
          fromPhase: fromPhase,
          mix: crossWeight);
    }
    const frontLight = .68;
    for (var i = 0; i < n; i++) {
      final j = i * 3;
      final x = xyz[j], y = xyz[j + 1], z = xyz[j + 2];
      final xView = c * x + s * z, zView = -s * x + c * z;
      final perspective = 3.9 / (3.9 - zView);
      sx[i] = size.width * .40 + (xView + shift) * scale * perspective;
      sy[i] = size.height * .51 - (y - 1) * scale * perspective;
      sz[i] = zView;
      final nx = c * normals[j] + s * normals[j + 2],
          nz = -s * normals[j] + c * normals[j + 2];
      final diffuse =
          math.max(0.0, -.38 * nx + .61 * normals[j + 1] + frontLight * nz);
      light[i] = .69 + .38 * diffuse;
    }
    if (chalkContact > 0 && chalkPin != null && mesh.rig != null) {
      mesh.rig!.reachChalk(sx, sy, c >= 0, chalkPin!, chalkContact);
    } else if (chalkApplause && !quiet && mesh.rig != null &&
        celebration.value > 0 && celebration.value < 1) {
      final t = celebration.value;
      final lift = math.sin(math.pi * t).clamp(0.0, 1.0);
      final separation = (6 + 17 * (1 - math.cos(math.pi * 6 * t))) *
          (size.shortestSide / 300);
      final center = Offset(size.width * .40, size.height * .61);
      mesh.rig!.reachChalk(sx, sy, true, center + Offset(separation, 0), lift);
      mesh.rig!.reachChalk(sx, sy, false, center - Offset(separation, 0), lift);
    }
    final ground = Offset(
        size.width * .40 + shift * scale, sy.reduce(math.max));
    canvas.drawOval(
        Rect.fromCenter(
            center: ground, width: scale * .72, height: scale * .065),
        Paint()..color = const Color(0x44302025));
    final faces = mesh.faces;
    final indices = <int>[];
    final depth = Float32List(faces.length ~/ 4);
    for (var t = 0; t < faces.length; t += 4) {
      if(pointing>.08 && (mesh.rig?.seams.contains(t)??false))continue;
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
      old.motionClip != motionClip ||
      old.skeleton != skeleton ||
      old.mesh != mesh ||
      old.yaw != yaw ||
      old.line != line ||
      old.mouth != mouth ||
      old.marked != marked ||
      old.quiet != quiet ||
      old.closeUp != closeUp ||
      old.previousMouth != previousMouth ||
      old.mouthFrom != mouthFrom ||
      old.faceSeconds != faceSeconds ||
      old.boardWatchFrom != boardWatchFrom ||
      old.boardWatchTo != boardWatchTo ||
      old.boardWatchBlend != boardWatchBlend ||
      old.fromClip != fromClip ||
      old.fromPose != fromPose ||
      old.fromReach != fromReach ||
      old.fromPhase != fromPhase ||
      old.aim != aim ||
      old.chalkContact != chalkContact ||
      old.chalkPin != chalkPin ||
      old.chalkApplause != chalkApplause ||
      old.walkShare != walkShare;
}
