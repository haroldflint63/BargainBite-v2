import 'dart:math';

/// A position in kilometers from the center of the Earth.
typedef Km3 = ({double x, double y, double z});

/// Predicts where a satellite is with SGP4, the standard model for the orbit
/// data that CelesTrak publishes.
///
/// This is the near-Earth half of the model, for orbits shorter than 225
/// minutes. Names follow "Revisiting Spacetrack Report #3" (Vallado, 2006), so
/// that the two can be compared line by line. `test/orbit_test.dart` checks it
/// against the reference code.
class Orbit {
  Orbit._(this.name, this.epoch, this._e, this._i, this._node, this._argp,
      this._m, double motion, double bstar)
      : _bstar = bstar {
    final cos2 = _cosI * _cosI;
    final beta2 = 1 - _e * _e;
    final beta = sqrt(beta2);

    // Recover the mean motion that the model uses.
    final d = 0.75 * _j2 * (3 * cos2 - 1) / (beta * beta2);
    final ak = pow(_ke / motion, 2 / 3);
    var del = d / (ak * ak);
    final a0 = ak * (1 - del * del - del * (1 / 3 + 134 * del * del / 81));
    del = d / (a0 * a0);
    _n = motion / (1 + del);
    _a = pow(_ke / _n, 2 / 3).toDouble();

    final con42 = 1 - 5 * cos2;
    _con41 = -con42 - 2 * cos2;
    _x1mth2 = 1 - cos2;
    _x7thm1 = 7 * cos2 - 1;

    // Drag. The model changes its reference height for very low orbits.
    final perigee = (_a * (1 - _e) - 1) * _earth;
    final low = perigee < 98 ? 20.0 : min(perigee - 78, 78.0);
    final s = low / _earth + 1;
    final q = pow((120 - low) / _earth, 4);
    final tsi = 1 / (_a - s);
    final eta = _eta = _a * _e * tsi;
    final eta2 = eta * eta;
    final eeta = _e * eta;
    final psi2 = (1 - eta2).abs();
    final coef = q * pow(tsi, 4);
    final coef1 = coef / pow(psi2, 3.5);
    final c2 = coef1 *
        _n *
        (_a * (1 + 1.5 * eta2 + eeta * (4 + eta2)) +
            0.375 * _j2 * tsi / psi2 * _con41 * (8 + 3 * eta2 * (8 + eta2)));
    _c1 = bstar * c2;
    final round = _e <= 1e-4;
    final c3 = round ? 0.0 : -2 * coef * tsi * _j3oj2 * _n * _sinI / _e;
    _c4 = 2 *
        _n *
        coef1 *
        _a *
        beta2 *
        (eta * (2 + 0.5 * eta2) +
            _e * (0.5 + 2 * eta2) -
            _j2 *
                tsi /
                (_a * psi2) *
                (-3 * _con41 * (1 - 2 * eeta + eta2 * (1.5 - 0.5 * eeta)) +
                    0.75 *
                        _x1mth2 *
                        (2 * eta2 - eeta * (1 + eta2)) *
                        cos(2 * _argp)));
    _c5 = 2 * coef1 * _a * beta2 * (1 + 2.75 * (eta2 + eeta) + eeta * eta2);

    // Slow turning of the orbit, caused by the Earth's shape.
    final p2 = 1 / pow(_a * beta2, 2);
    final cos4 = cos2 * cos2;
    final t1 = 1.5 * _j2 * p2 * _n;
    final t2 = 0.5 * t1 * _j2 * p2;
    final t3 = -0.46875 * _j4 * p2 * p2 * _n;
    _mDot = _n +
        0.5 * t1 * beta * _con41 +
        0.0625 * t2 * beta * (13 - 78 * cos2 + 137 * cos4);
    _argpDot = -0.5 * t1 * con42 +
        0.0625 * t2 * (7 - 114 * cos2 + 395 * cos4) +
        t3 * (3 - 36 * cos2 + 49 * cos4);
    final nodeDot1 = -t1 * _cosI;
    _nodeDot = nodeDot1 +
        (0.5 * t2 * (4 - 19 * cos2) + 2 * t3 * (3 - 7 * cos2)) * _cosI;
    _omgCof = bstar * c3 * cos(_argp);
    _mCof = round ? 0 : -2 / 3 * coef * bstar / eeta;
    _nodeCof = 3.5 * beta2 * nodeDot1 * _c1;
    _t2Cof = 1.5 * _c1;
    _lCof = -0.25 *
        _j3oj2 *
        _sinI *
        (3 + 5 * _cosI) /
        max((1 + _cosI).abs(), 1.5e-12);
    _ayCof = -0.5 * _j3oj2 * _sinI;
    _delM0 = pow(1 + eta * cos(_m), 3).toDouble();

    _simple = perigee < 220;
    if (_simple) return;
    final c1sq = _c1 * _c1;
    _d2 = 4 * _a * tsi * c1sq;
    final t = _d2 * tsi * _c1 / 3;
    _d3 = (17 * _a + s) * t;
    _d4 = 0.5 * t * _a * tsi * (221 * _a + 31 * s) * _c1;
    _t3Cof = _d2 + 2 * c1sq;
    _t4Cof = 0.25 * (3 * _d3 + _c1 * (12 * _d2 + 10 * c1sq));
    _t5Cof = 0.2 *
        (3 * _d4 +
            12 * _c1 * _d3 +
            6 * _d2 * _d2 +
            15 * c1sq * (2 * _d2 + c1sq));
  }

  /// Reads one record of CelesTrak's JSON. Null when it is incomplete, or the
  /// orbit is too high for this model.
  static Orbit? fromJson(Object? json) {
    if (json
        case {
          'OBJECT_NAME': final String name,
          'EPOCH': final String epoch,
          'MEAN_MOTION': final num perDay,
          'ECCENTRICITY': final num eccentricity,
          'INCLINATION': final num inclination,
          'RA_OF_ASC_NODE': final num node,
          'ARG_OF_PERICENTER': final num pericenter,
          'MEAN_ANOMALY': final num anomaly,
          'BSTAR': final num bstar,
        } when perDay > 1440 / 225 && eccentricity >= 0 && eccentricity < 1) {
      final at = DateTime.tryParse('${epoch}Z');
      if (at == null) return null;
      return Orbit._(
        name,
        at,
        eccentricity.toDouble(),
        inclination * _radian,
        node * _radian,
        pericenter * _radian,
        anomaly * _radian,
        perDay * 2 * pi / 1440,
        bstar.toDouble(),
      );
    }
    return null;
  }

  final String name;

  /// When the orbit was measured, in UTC. Predictions get worse with distance
  /// from it.
  final DateTime epoch;

  final double _e, _i, _node, _argp, _m, _bstar;
  late final double _cosI = cos(_i);
  late final double _sinI = sin(_i);
  late final double _n, _a, _eta, _con41, _x1mth2, _x7thm1;
  late final double _c1, _c4, _c5, _mDot, _argpDot, _nodeDot;
  late final double _omgCof, _mCof, _nodeCof, _t2Cof, _lCof, _ayCof, _delM0;
  late final bool _simple;
  double _d2 = 0, _d3 = 0, _d4 = 0, _t3Cof = 0, _t4Cof = 0, _t5Cof = 0;

  // The WGS-72 constants that these orbits are fitted with.
  static const _radian = pi / 180;
  static const _earth = 6378.135;
  static final _ke = 60 / sqrt(_earth * _earth * _earth / 398600.8);
  static const _j2 = 0.001082616;
  static const _j3oj2 = -0.00000253881 / _j2;
  static const _j4 = -0.00000165597;

  /// The position [minutes] after [epoch], in the TEME frame, which does not
  /// turn with the Earth. Null once the model says it has fallen.
  Km3? after(double minutes) {
    final t = minutes;
    final mdf = _m + _mDot * t;
    final argpdf = _argp + _argpDot * t;
    final node = _node + _nodeDot * t + _nodeCof * t * t;
    var argp = argpdf;
    var m = mdf;
    var tempA = 1 - _c1 * t;
    var tempE = _bstar * _c4 * t;
    var tempL = _t2Cof * t * t;
    if (!_simple) {
      final shift =
          _omgCof * t + _mCof * (pow(1 + _eta * cos(mdf), 3) - _delM0);
      m = mdf + shift;
      argp = argpdf - shift;
      final t3 = t * t * t;
      final t4 = t3 * t;
      tempA -= _d2 * t * t + _d3 * t3 + _d4 * t4;
      tempE += _bstar * _c5 * (sin(m) - sin(_m));
      tempL += _t3Cof * t3 + t4 * (_t4Cof + t * _t5Cof);
    }
    final a = _a * tempA * tempA;
    final e = max(_e - tempE, 1e-6);
    if (a < 0.95 || e >= 1) return null;
    m += _n * tempL;

    // Long-period terms.
    final axn = e * cos(argp);
    final per = 1 / (a * (1 - e * e));
    final ayn = e * sin(argp) + per * _ayCof;
    final u = (m + argp + per * _lCof * axn) % (2 * pi);

    // Kepler's equation, by Newton's method.
    var eo = u;
    for (var i = 0; i < 10; i++) {
      final step = (u - ayn * cos(eo) + axn * sin(eo) - eo) /
          (1 - cos(eo) * axn - sin(eo) * ayn);
      eo += step.clamp(-0.95, 0.95);
      if (step.abs() < 1e-12) break;
    }
    final sinE = sin(eo);
    final cosE = cos(eo);

    // Short-period terms.
    final eCos = axn * cosE + ayn * sinE;
    final eSin = axn * sinE - ayn * cosE;
    final el2 = axn * axn + ayn * ayn;
    final pl = a * (1 - el2);
    if (pl < 0) return null;
    final r = a * (1 - eCos);
    final beta = sqrt(1 - el2);
    final k = eSin / (1 + beta);
    final sinU = a / r * (sinE - ayn - axn * k);
    final cosU = a / r * (cosE - axn + ayn * k);
    final sin2U = 2 * cosU * sinU;
    final cos2U = 1 - 2 * sinU * sinU;
    final t1 = 0.5 * _j2 / pl;
    final t2 = t1 / pl;
    final radius =
        r * (1 - 1.5 * t2 * beta * _con41) + 0.5 * t1 * _x1mth2 * cos2U;
    if (radius < 1) return null;
    final su = atan2(sinU, cosU) - 0.25 * t2 * _x7thm1 * sin2U;
    final nodeK = node + 1.5 * t2 * _cosI * sin2U;
    final incK = _i + 1.5 * t2 * _cosI * _sinI * cos2U;

    final km = radius * _earth;
    return (
      x: km * (cos(nodeK) * cos(su) - sin(nodeK) * cos(incK) * sin(su)),
      y: km * (sin(nodeK) * cos(su) + cos(nodeK) * cos(incK) * sin(su)),
      z: km * sin(incK) * sin(su),
    );
  }

  /// The point on the ground below the satellite, and its height, at [time].
  GroundPoint? over(DateTime time) {
    final p = after(
        time.difference(epoch).inMilliseconds / Duration.millisecondsPerMinute);
    if (p == null) return null;
    final turn = _siderealAngle(time);
    return GroundPoint.fromKm((
      x: p.x * cos(turn) + p.y * sin(turn),
      y: p.y * cos(turn) - p.x * sin(turn),
      z: p.z,
    ));
  }

  /// How far the Earth has turned, in radians.
  static double _siderealAngle(DateTime time) {
    final days =
        time.toUtc().millisecondsSinceEpoch / Duration.millisecondsPerDay +
            2440587.5 -
            2451545;
    final t = days / 36525;
    final degrees = 280.46061837 +
        360.98564736629 * days +
        t * t * (0.000387933 - t / 38710000);
    return degrees % 360 * _radian;
  }
}

/// A place given by latitude and longitude in degrees, and height above the
/// ground.
class GroundPoint {
  const GroundPoint(this.latitude, this.longitude, [this.heightKm = 0]);

  /// From a position that turns with the Earth.
  factory GroundPoint.fromKm(Km3 p) {
    final flat = sqrt(p.x * p.x + p.y * p.y);
    var latitude = atan2(p.z, flat);
    var normal = _equator;
    for (var i = 0; i < 5; i++) {
      normal = _equator / sqrt(1 - _e2 * pow(sin(latitude), 2));
      latitude = atan2(p.z + normal * _e2 * sin(latitude), flat);
    }
    final height = cos(latitude) > 1e-6
        ? flat / cos(latitude) - normal
        : p.z.abs() - normal * (1 - _e2);
    return GroundPoint(latitude * 180 / pi, atan2(p.y, p.x) * 180 / pi, height);
  }

  final double latitude;
  final double longitude;
  final double heightKm;

  static const _equator = 6378.137;
  static const _e2 = 0.00669437999014;
  static const _mean = 6371.0;

  double _angleTo(GroundPoint other) {
    final a = latitude * pi / 180;
    final b = other.latitude * pi / 180;
    final d = (longitude - other.longitude) * pi / 180;
    return acos((sin(a) * sin(b) + cos(a) * cos(b) * cos(d)).clamp(-1.0, 1.0));
  }

  /// Distance along the ground.
  double kmTo(GroundPoint other) => _mean * _angleTo(other);

  /// How high this satellite stands in the sky at [place], in degrees.
  double elevationFrom(GroundPoint place) {
    final angle = _angleTo(place);
    return atan2(cos(angle) - _mean / (_mean + heightKm), sin(angle)) *
        180 /
        pi;
  }
}
